import 'dart:math' as math;
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/models/result.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../models/app_state.dart';
import 'dart:ui' show Color;
import '../../../models/infinite_header.dart';
import '../../../models/node_lifecycle.dart';
import '../../../models/node_tree.dart';
import '../../../models/plan_checks.dart';
import '../../../models/red_days.dart';
import '../../../models/calendar_marks.dart';
import '../../../models/plan_progress.dart';
import '../../../models/periodic_review.dart';
import '../../../models/domain_models.dart';
import '../../../models/tracker_levels.dart';
import '../../timer/service/timer_service.dart';
import '../../../models/pomodoro_color_pair.dart';
import '../../remote/provider/auth_provider.dart';
import '../../remote/service/auth_api_service.dart' show SignedIn;
import 'local_db_provider.dart';
import '../../../ui/widget/common/max_lines_formatter.dart';
import '../../../core/utils/new_id.dart';
import 'dart:convert';
import '../../../core/utils/fingerprint.dart';
import '../../../models/sync_outcome.dart';
import '../service/backup_file_service.dart';
import '../../platform/measure_notice.dart';
import '../../platform/platform_bridge.dart';

final appStateProvider = NotifierProvider<AppStateNotifier, AppState>(
  AppStateNotifier.new,
);

class AppStateNotifier extends Notifier<AppState> {
  Timer? _clockTimer;

  /// 측정이 없을 때 '지금'을 다시 그리는 간격. '지금' 값은 늘 실제 시계에서
  /// 읽으므로 이 간격은 다시 그리는 횟수만 줄인다(날짜가 바뀌면 바로 그림).
  static const _idlePushMs = 30000;

  @override
  AppState build() {
    _startTicker();
    ref.onDispose(() {
      _clockTimer?.cancel();
    });
    Future.microtask(_loadInitialFromDb);
    return AppState.initial();
  }

  void _startTicker() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _tick(force: false),
    );
  }

  /// 앱이 다시 앞으로 왔을 때: 다음 틱을 기다리지 않고 바로 '지금'을 맞추고
  /// 쉬는 동안 지난 시험 단계를 따라잡는다.
  void refreshClock() => _tick(force: true);

  /// 사용자 동작이 쓰는 '지금': 다시 그리기 간격과 상관없이 실제 시계
  int _actionNow() {
    _tick(force: true);
    return state.nowEpochMs;
  }

  /// 앱 바깥에서 그 순간 [at]에 한 동작의 측정 시각. 그때까지 지난 시험
  /// 단계는 넘긴다.
  int _nowAt(ClockStamp at) {
    final now = state.measureClock?.timelineAt(at) ?? at.wallMs;
    _catchUpExam(now);
    return now;
  }

  /// 상태 표시줄의 종료(뼈대 (최신):189): 모두 멈추기와 같고 기록은 저장한다.
  /// 결과 창은 띄우지 않는다(등록 없이 넘기기와 같은 저장). 그 측정이 이미
  /// 끝났으면 아무것도 안 한다.
  void stopFromStatusBar(MeasureStop stop) {
    if (state.pendingStopResult != null) return;
    final run = state.activeRun;
    final ex = state.activeExamRun;
    if (run != null && run.sessionId == stop.key) {
      stopActiveTimer(at: stop.at);
    } else if (ex != null && examMeasureKey(ex) == stop.key) {
      stopEntireExam(at: stop.at);
    } else {
      return;
    }
    finalizeStopResult(registerToPlanner: false);
  }

  /// 앱 바깥에서 받아 둔 것을 처리한다: 상태 표시줄의 종료, 위젯의 루틴 체크,
  /// 알림·위젯을 눌러 연 곳. 눌러서 연 곳으로 옮겼으면 true(메인 페이지 위에
  /// 다른 화면이 떠 있으면 부른 쪽이 메인 페이지로 돌아간다).
  bool applyPlatformInbox(PlatformInbox inbox) {
    if (inbox.stop case final stop?) stopFromStatusBar(stop);
    for (final c in inbox.routineChecks) {
      toggleRoutine(c.routineId, c.done, day: state.dayOf(c.atMs));
    }
    return switch (inbox.open) {
      final open? => openFromOutside(open),
      null => false,
    };
  }

  /// 알림·위젯을 눌러 들어온 곳(연결 (최신):51~54)으로 옮긴다. 메인 탭이 막혀
  /// 있으면 그대로 두고 false.
  bool openFromOutside(String where) {
    switch (where) {
      case 'tracker':
        return selectMainTab(.tracker) == null;
      case 'reminder_routine':
        return navigateTo(mainTab: .reminder, reminderBranch: .routine) == null;
      default:
        if (where != 'reminder_review' &&
            !where.startsWith('reminder_review:')) {
          return false;
        }
        if (navigateTo(mainTab: .reminder, reminderBranch: .review) != null) {
          return false;
        }
        final kind = where.split(':').skip(1).firstOrNull;
        if (kind != null) setReminderReviewKind(ReviewKind.fromKey(kind));
        return true;
    }
  }

  /// '지금'을 실제 시계로 맞추고, 시간이 다 된 시험 단계를 넘긴다.
  /// 측정 중이면 '지금'은 측정 시계(단조 시계)를 따르고, 30초마다 앱이 살아
  /// 있던 때를 저장한다. 측정이 없으면 [_idlePushMs]마다·날짜가 바뀔 때만
  /// 다시 그린다.
  void _tick({required bool force}) {
    final r = AppClock.read();
    final mc = state.measureClock;
    final now = mc?.timelineAt(r) ?? r.wallMs;
    if (mc != null && mc.aliveIsStale(r)) {
      state = state.copyWith(measureClock: mc.withAlive(r));
      _persist();
    }
    final today = StudyDateUtils.dayIndexFromEpochMs(
      now,
      dayStart: state.dayStartTime,
    );
    final hasActiveClock =
        (state.activeRun != null && !state.activeRun!.paused) ||
        state.activeExamRun != null;
    final stale = (now - state.nowEpochMs).abs() >= _idlePushMs;
    if (!force && !hasActiveClock && !stale && today == state.todayIndex) {
      return;
    }
    final minuteTurned = now ~/ 60000 != state.nowEpochMs ~/ 60000;
    state = state.copyWith(nowEpochMs: now, todayIndex: today);
    _catchUpExam(now);
    if (force || minuteTurned) {
      _syncExpiry();
      _addMissingChecks();
    }
  }

  /// 시간이 지났는데 기록이 없는 계획을 확인 필요로(한 계획에 한 번)
  void _addMissingChecks() {
    final add = state.missingChecks;
    if (add.isEmpty) return;
    state = state.copyWith(checks: [...state.checks, ...add]);
    _persist();
  }

  /// 앱을 켤 때: 마지막 사용자의 프로필 DB를 열어(처음이면 예시 데이터)
  /// 그 상태로 시작한다.
  Future<void> _loadInitialFromDb() async {
    final db = ref.read(sqliteServiceProvider);
    final user = await ref.read(sessionStoreProvider).lastUser();
    await db.openForUser(isGuest: user.isGuest, uuid: user.uuid);
    await db.seedIfFresh(await ref.read(appSeedLoaderProvider)());
    final inbox = await PlatformBridge.takeInbox();
    state = _profileState(
      await db.loadCollection('app_state_v1'),
      user,
    ).withTrackerStartMode();
    // 앱 엔진이 없는 동안 상태 표시줄에서 종료했으면 그때 멈춘 기록으로 남긴다.
    // 측정 알림이 계속 떠 있었으면(서비스가 살아 있음) 앱이 죽은 것이 아니므로
    // 이어서 잰다.
    applyPlatformInbox(inbox);
    if (!_measureAliveOutside(inbox.aliveMeasureKey)) {
      _recoverDeadMeasurement();
    }
    _syncExpiry();
    _addMissingChecks();
  }

  /// 지금 측정이 앱 바깥(측정 알림 서비스)에서 [aliveKey]로 살아 있었는지
  bool _measureAliveOutside(String? aliveKey) {
    if (aliveKey == null) return false;
    final run = state.activeRun;
    final ex = state.activeExamRun;
    return (run != null && run.sessionId == aliveKey) ||
        (ex != null && examMeasureKey(ex) == aliveKey);
  }

  /// 앱을 켤 때 재던 측정(일시정지 아님)이 남아 있으면 앱이 그사이 죽은 것
  /// (기기를 다시 켠 경우, 웹 새로고침 포함): 단조 시계로 이어 잴 수 없으므로
  /// 마지막으로 살아 있던 때까지를 기록으로 남기고, 그때 재던 구간은 끝을
  /// 비운 '앱이 죽은 기록'으로 둔 뒤 기록 고치기 창을 연다.
  void _recoverDeadMeasurement() {
    if (state.pendingStopResult != null) return;
    final run = state.activeRun;
    final ex = state.activeExamRun;
    final running = run != null && !run.paused;
    if (!running && ex == null) return;
    // 측정 시각 → 벽시계: 마지막으로 살아 있던 때 기준(시계가 없던 예전
    // 저장본은 옮기지 않음). 아래에서 결과를 직접 옮기므로 시계는 먼저 비운다.
    final mc = state.measureClock;
    final shift = mc?.shiftToWallAt(mc.alive) ?? 0;
    state = state.copyWith(clearMeasureClock: true);
    final before = {for (final l in state.trackerLogs) l.id};

    TrackerLogEntry? crashed;
    if (running) {
      // 마지막 생존 때까지 닫는다. 그때 재던 조각이 앱이 죽은 기록이 된다.
      final open = run.openSegStart!;
      final end = mc?.aliveTimelineMs ?? open;
      final segments = _closedSegments(run, end);
      final openPieces = segments.length - run.segments.length;
      state = state.copyWith(
        pendingStopResult: StopResultPayload(
          startMs: run.startMs,
          endMs: end,
          totalSeconds: segments.fold<double>(0, (a, s) => a + s.seconds),
          pauses: run.pauses,
          target: state.trackerTarget,
          laps: run.laps,
          sessionId: run.sessionId,
          segments: segments,
        ).shifted(shift),
      );
      finalizeStopResult(registerToPlanner: false);
      if (openPieces == 0) {
        // 열린 조각을 하나도 닫지 못함(끝을 모름): 시작만 아는 기록
        final tg = state.trackerTarget;
        crashed = TrackerLogEntry(
          id: '${run.sessionId}_crashed',
          sessionId: run.sessionId,
          startMs: open + shift,
          nodeId: tg?.nodeId,
          barId: tg?.barId,
          title: _barTitle(tg?.barId),
          crashed: true,
        );
        state = state.copyWith(trackerLogs: [...state.trackerLogs, crashed]);
      }
    } else {
      final tpl = state.activeExamTemplate;
      if (tpl != null) {
        final end = mc?.aliveTimelineMs ?? ex!.stepStartMs;
        // 시험 단계는 시각이 정해져 있다: 살아 있던 때까지 지난 경계는 넘긴다
        _catchUpExam(end);
        final cur = state.activeExamRun;
        if (cur != null) {
          _finishExamRun(
            tpl,
            cur,
            _outcomesWithStepEnded(cur, tpl, atMs: end, skip: false),
            endMs: end,
          );
        }
        state = state.copyWith(
          pendingStopResult: state.pendingStopResult?.shifted(shift),
        );
        finalizeStopResult(registerToPlanner: false);
      }
    }
    if (crashed == null) {
      final added = [
        for (final l in state.trackerLogs)
          if (!before.contains(l.id)) l,
      ]..sort((a, b) => a.startMs.compareTo(b.startMs));
      final last = added.lastOrNull;
      if (last != null) {
        crashed = last.asCrashed(lastAliveMs: mc == null ? null : last.endMs);
        state = state.copyWith(
          trackerLogs: [
            for (final l in state.trackerLogs) l.id == last.id ? crashed : l,
          ],
        );
      }
    }
    state = state.copyWith(
      clearActiveRun: true,
      clearActiveExamRun: true,
      clearPendingStopResult: true,
      crashFixLogId: crashed?.id,
      mainTab: crashed == null ? null : MainNavTab.tracker,
      trackerSubTab: crashed == null ? null : TrackerSubTab.log,
    );
    _persist();
  }

  /// 계획 [barId]의 제목(기록 제목). 없으면 빈 글자.
  String _barTitle(String? barId) =>
      state.bars.where((b) => b.id == barId).firstOrNull?.title ?? '';

  /// 앱이 죽은 기록의 고치기 창을 열었음(다시 열지 않게)
  void clearCrashFix() {
    if (state.crashFixLogId == null) return;
    state = state.copyWith(clearCrashFixLogId: true);
    _persist();
  }

  /// 프로필 DB에서 읽은 앱 상태를 [user]의 상태로. 저장본이 없으면 처음 상태
  /// (기기에서 한 번 마친 온보딩은 그대로).
  AppState _profileState(Object? saved, UserAccount user) {
    final base = AppState.initial().copyWith(
      initialized: true,
      hasCompletedOnboarding: state.hasCompletedOnboarding,
    );
    final loaded = saved is Map<String, dynamic>
        ? base.mergePersisted(saved)
        : base;
    return loaded.copyWith(user: user).withPeriodicReviewStart();
  }

  /// 프로필 바꾸기(로그인·로그아웃): 지금 프로필 DB에 저장 → 대상 DB 열기
  /// (게스트에서 들어갈 때 대상이 비어 있으면 게스트 데이터를 옮김) → 대상
  /// 상태로 통째로 교체 → 마지막 사용자 기록. 다른 프로필의 데이터가 섞이지 않는다.
  Future<void> _switchProfile(UserAccount target) async {
    final from = state.user;
    if (!from.isGuest && from.uuid == target.uuid) {
      state = state.copyWith(user: target);
      await _persist();
      await ref.read(sessionStoreProvider).save(target);
      return;
    }
    await _persist();
    final db = ref.read(sqliteServiceProvider);
    if (from.isGuest && !target.isGuest) {
      await db.mergeGuestIntoUser(target.uuid);
    } else {
      await db.openForUser(isGuest: target.isGuest, uuid: target.uuid);
    }
    state = _profileState(await db.loadCollection('app_state_v1'), target);
    await _persist();
    await ref.read(sessionStoreProvider).save(target);
  }

  Future<void> _persist() async {
    final db = ref.read(sqliteServiceProvider);
    await db.openForUser(isGuest: state.user.isGuest, uuid: state.user.uuid);
    await db.saveCollection('app_state_v1', state.toPersistJson());
  }

  /// 데이터 초기화: 지금 프로필 DB의 앱 데이터와 스냅샷을 지운다. 로그인
  /// 계정은 남기고, 예시 데이터는 다시 넣지 않는다. 서버 판과 맞춘 기록은
  /// 지워서 내려받기로 서버 저장본을 다시 받을 수 있게 한다.
  Future<void> resetAppData() async {
    final db = ref.read(sqliteServiceProvider);
    await db.openForUser(isGuest: state.user.isGuest, uuid: state.user.uuid);
    await db.clearAppData();
    state = AppState.initial()
        .copyWith(
          initialized: true,
          user: state.user,
          hasCompletedOnboarding: state.hasCompletedOnboarding,
        )
        .withPeriodicReviewStart();
    state = state.copyWith(user: state.user.afterDataReset(_dataFingerprint));
    await _persist();
  }

  // ──────────────────── 인증 · 온보딩 · 동기화 ────────────────────

  Future<Result<UserAccount>> login({
    required String id,
    required String password,
  }) async {
    final res = await ref
        .read(authApiServiceProvider)
        .login(id: id, password: password);
    final signed = await _signIn(res);
    if (signed is Success<UserAccount>) await _afterLogin();
    return signed;
  }

  /// 이미 있는 계정으로 로그인한 뒤: 나에게 맞추기는 띄우지 않는다(마친 것으로).
  /// 이 기기에서 서버와 맞춘 적 없는 프로필이 처음 상태 그대로면, 그 상태를
  /// 동기화 기준으로 삼는다. 그래야 새 기기의 첫 내려받기가 "둘 다 바뀌었어요"
  /// 충돌 없이 서버 저장본을 받는다. 게스트 데이터를 옮겨 왔거나 이 기기에
  /// 쓰던 데이터가 있으면 기준을 두지 않는다(내려받기가 충돌로 묻는다).
  Future<void> _afterLogin() async {
    // 처음 상태와 비교한다. 주기 복습 시작일은 프로필을 만든 날이라(사용자가
    // 만든 것이 아님) 지금 프로필의 값을 그대로 쓴다.
    final empty = _profileState(
      null,
      state.user,
    ).copyWith(periodicReviewSinceDay: state.periodicReviewSinceDay);
    final fresh =
        state.user.syncRevision == null &&
        _dataFingerprint == _fingerprintOfData(empty);
    state = state.copyWith(hasCompletedOnboarding: true);
    if (fresh) {
      state = state.copyWith(user: state.user.afterDataReset(_dataFingerprint));
    }
    await _persist();
  }

  Future<Result<UserAccount>> signup({
    required String id,
    required String nickname,
    required String password,
    String email = '',
  }) async {
    final res = await ref
        .read(authApiServiceProvider)
        .signup(id: id, nickname: nickname, password: password, email: email);
    return _signIn(res);
  }

  /// 로그인·가입 성공: 서버가 준 토큰을 계정 밖(기기 세션 저장소)에 두고
  /// 프로필을 바꾼다. 토큰은 앱 상태·프로필 DB·동기화 스냅샷에 들어가지 않는다.
  /// 서버 없이 들어오면(토큰 null) 그 계정의 예전 토큰도 지운다.
  Future<Result<UserAccount>> _signIn(Result<SignedIn> res) async {
    switch (res) {
      case Failure(:final message, :final statusCode):
        return Failure(message, statusCode: statusCode);
      case Success(data: (:final account, :final token)):
        await ref.read(sessionStoreProvider).saveToken(account.uuid, token);
        await _switchProfile(account);
        return Success(account);
    }
  }

  Future<UserAccount> socialLogin(String providerName) async {
    final res = await ref
        .read(authApiServiceProvider)
        .socialLogin(providerName);
    final user = (res as Success<UserAccount>).data;
    await ref.read(sessionStoreProvider).saveToken(user.uuid, null);
    await _switchProfile(user);
    return user;
  }

  Future<void> continueAsGuest() => _switchProfile(UserAccount.guest);

  /// 로그아웃: 나가는 계정의 토큰을 지우고 게스트로 바꾼다.
  Future<void> logout() async {
    if (!state.user.isGuest) {
      await ref.read(sessionStoreProvider).saveToken(state.user.uuid, null);
    }
    await _switchProfile(UserAccount.guest);
  }

  Future<void> applyOnboardingSettings({
    ThemeSetting? theme,
    int? weekStart,
    String? dayStart,
    String? firstAreaName,
    String? firstAreaColorHex,
    List<({String name, String? colorHex})> firstAreaChildren = const [],
    int? focusMin,
    int? breakMin,
    List<int>? reviewIntervals,
    String? motivationQuote,
  }) async {
    assert(
      dayStart == null || StudyDateUtils.isClockHm(dayStart),
      '하루 시작 시각은 HH:MM: $dayStart',
    );
    // 첫 영역과 그 바로 아래 노드는 사용자가 적은 것만 만든다. 그 밖의
    // 노드·줄은 자동으로 넣지 않는다(issues_1208 O-1·O-6).
    final area = firstAreaName?.trim() ?? '';
    if (area.isNotEmpty) {
      final rootId = addNode(name: area, colorHex: firstAreaColorHex);
      // 색을 따로 정하지 않은 하위는 영역 색을 따른다
      for (final kid in firstAreaChildren) {
        if (kid.name.trim().isNotEmpty) {
          addNode(parentId: rootId, name: kid.name, colorHex: kid.colorHex);
        }
      }
    }

    if (dayStart != null) _setDayStart(dayStart);
    state = state.copyWith(
      hasCompletedOnboarding: true,
      themeSetting: theme ?? state.themeSetting,
      weekStartDay: weekStart,
      defaultFocusMin: focusMin ?? state.defaultFocusMin,
      defaultBreakMin: breakMin ?? state.defaultBreakMin,
      reviewIntervals: (reviewIntervals != null && reviewIntervals.isNotEmpty)
          ? reviewIntervals
          : state.reviewIntervals,
      // 줄을 모두 비우면 빈 문구(띠가 보이지 않음, issues_1208b AP)
      motivationQuote: motivationQuote == null
          ? null
          : limitLines(motivationQuote.trim()),
      // 시험 중이면 트래커에 머문다(J-5)
      mainTab: state.mainNavBlock(.dash) == null ? .dash : null,
    );
    await _persist();
  }

  /// 이 기기 앱 데이터의 지문(계정 줄은 빼고: 동기화하면 계정 줄이 바뀐다)
  String get _dataFingerprint => _fingerprintOfData(state);

  static String _fingerprintOfData(AppState s) =>
      fingerprintOf(jsonEncode(s.toPersistJson()..remove('user')));

  /// 마지막으로 서버와 맞춘 뒤 이 기기에서 바뀐 것이 있음
  bool get changedSinceSync => _dataFingerprint != state.user.syncedFingerprint;

  /// 서버와 맞췄음: 판 번호·지문·때를 남긴다
  Future<void> _markSynced(int revision) async {
    state = state.copyWith(
      user: state.user.copyWith(
        lastSyncMs: AppClock.nowMs(),
        syncRevision: revision,
        syncedFingerprint: _dataFingerprint,
      ),
    );
    await _persist();
  }

  /// 올리기(이 기기 → 서버). 마지막으로 맞춘 뒤 서버도 바뀌었으면, 이 기기도
  /// 바뀌었을 때만 충돌([SyncConflict]). [force]면 서버 것을 덮어쓴다.
  Future<SyncOutcome> uploadToServer({bool force = false}) async {
    assert(!state.user.isGuest, '게스트는 서버와 동기화하지 않는다');
    await _persist();
    final snap = await ref.read(sqliteServiceProvider).exportFullSnapshot();
    final res = await ref
        .read(authApiServiceProvider)
        .uploadSnapshot(
          token: await ref.read(sessionStoreProvider).tokenFor(state.user.uuid),
          baseRevision: state.user.syncRevision,
          force: force,
          snapshot: snap,
        );
    switch (res) {
      case Failure(:final message):
        return SyncFailed(message);
      case Success(data: Uploaded(:final revision)):
        await _markSynced(revision);
        return const SyncDone('이 기기의 데이터를 서버에 올렸어요.');
      case Success(data: ServerAhead()):
        return changedSinceSync
            ? const SyncConflict()
            : const SyncFailed('서버에 더 새 저장본이 있어요. 내려받기로 받아 주세요.');
    }
  }

  /// 내려받기(서버 → 이 기기). 서버가 마지막으로 맞춘 판에서 바뀌었고 이
  /// 기기도 바뀌었으면 충돌([SyncConflict]). [force]면 이 기기 것을 서버 것으로 바꾼다.
  Future<SyncOutcome> downloadFromServer({bool force = false}) async {
    assert(!state.user.isGuest, '게스트는 서버와 동기화하지 않는다');
    final res = await ref
        .read(authApiServiceProvider)
        .downloadSnapshot(
          token: await ref.read(sessionStoreProvider).tokenFor(state.user.uuid),
        );
    switch (res) {
      case Failure(:final message):
        return SyncFailed(message);
      case Success(data: null):
        return const SyncFailed('서버에 저장본이 없어요. 먼저 올려 주세요.');
      case Success(data: final ServerSnapshot server):
        if (!force && server.revision == state.user.syncRevision) {
          return const SyncDone('서버에 새로 바뀐 것이 없어요.');
        }
        if (!force && changedSinceSync) return const SyncConflict();
        final applied = await _replaceData(server.snapshot);
        if (!applied) return const SyncFailed('서버 저장본을 읽지 못했어요.');
        await _markSynced(server.revision);
        return const SyncDone('서버 저장본으로 바꿨어요.');
    }
  }

  /// 지금 프로필의 앱 데이터를 [snapshot]으로 통째로 바꾼다(계정은 그대로).
  /// 앱 데이터가 없는 스냅샷이면 아무것도 바꾸지 않고 false.
  Future<bool> _replaceData(Map<String, dynamic> snapshot) async {
    final cols = snapshot['collections'];
    if (cols is! Map<String, dynamic> ||
        cols['app_state_v1'] is! Map<String, dynamic>) {
      return false;
    }
    final db = ref.read(sqliteServiceProvider);
    await db.openForUser(isGuest: state.user.isGuest, uuid: state.user.uuid);
    await db.clearAppData();
    await db.importFullSnapshot(snapshot);
    state = _profileState(await db.loadCollection('app_state_v1'), state.user);
    await _persist();
    return true;
  }

  /// 내보내기: 지금 프로필 DB의 모든 칸을 파일 하나(JSON)로 저장. 돌려주는
  /// 글자는 스낵바 문구이고, 알릴 것이 없으면 null.
  Future<String?> exportBackup() async {
    await _persist();
    final db = ref.read(sqliteServiceProvider);
    final snap = await db.exportFullSnapshot();
    final stem = db.currentDbFileName.replaceAll(RegExp(r'\.db$'), '');
    final fileName =
        '${stem}_${StudyDateUtils.isoFromDayIndex(state.todayIndex)}.json';
    try {
      final files = ref.read(backupFileServiceProvider);
      final saved = await files.save(fileName, jsonEncode(snap));
      if (saved) return '$fileName 으로 내보냈어요.';
      return files.announcesCancel ? '내보내기를 취소했어요.' : null;
    } catch (_) {
      return '파일을 저장하지 못했어요.';
    }
  }

  /// 가져오기: 내보낸 파일의 글자로 지금 프로필의 앱 데이터를 바꾼다.
  Future<String> importBackup(String text) async {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      decoded = null;
    }
    if (decoded is! Map<String, dynamic> || !await _replaceData(decoded)) {
      return '스터디 트래커 백업 파일이 아니에요.';
    }
    return '백업 파일로 바꿨어요.';
  }

  // ──────────────────── 내비게이션 · 레이아웃 · 설정 ────────────────────

  /// 메인 탭 바꾸기. 막히면([AppState.mainNavBlock]) 그대로 두고 이유를 돌려준다.
  LeaveBlock? selectMainTab(MainNavTab tab) {
    final block = state.mainNavBlock(tab);
    if (block != null) return block;
    if (tab == .planner) {
      final pinned = state.pinnedPlannerMain == 'areas'
          ? PlannerSubTab.areas
          : PlannerSubTab.planner;
      state = state.copyWith(mainTab: tab, plannerSubTab: pinned);
    } else if (tab == .tracker && state.measuringTab != null) {
      // 측정 중에 트래커로 돌아오면 측정 칸을 연다(J-5)
      final m = state.measuringTab!;
      state = state.copyWith(mainTab: tab, trackerSubTab: m);
    } else {
      state = state.copyWith(mainTab: tab);
    }
    return null;
  }

  /// 메인 탭·칸으로 옮기기. 메인 탭이 막히면([AppState.mainNavBlock]) 그대로
  /// 두고 이유를 돌려준다. 화면 안 바로가기는 [viaShortcut].
  LeaveBlock? navigateTo({
    required MainNavTab mainTab,
    PlannerSubTab? plannerSub,
    TrackerSubTab? trackerSub,
    AnalysisSubTab? analysisSub,
    ReminderBranch? reminderBranch,
    PlannerInputMode? plannerMode,
    int? jumpDay,
    bool viaShortcut = false,
  }) {
    final leave = state.mainNavBlock(mainTab, viaShortcut: viaShortcut);
    if (leave != null) return leave;
    // 그 칸이 막혀 있으면: 측정 중이면 측정 칸, 결과 창 처리 중이면 지금 칸
    final TrackerSubTab? tracker = trackerSub == null
        ? null
        : switch (state.trackerNavBlock(trackerSub)) {
            null => trackerSub,
            .measuring => state.measuringTab,
            .pendingResult => state.trackerSubTab,
          };
    state = state.copyWith(
      mainTab: mainTab,
      plannerSubTab: plannerSub ?? state.plannerSubTab,
      trackerSubTab: tracker ?? state.trackerSubTab,
      analysisSubTab: analysisSub ?? state.analysisSubTab,
      reminderBranch: reminderBranch ?? state.reminderBranch,
      plannerInputMode: plannerMode ?? state.plannerInputMode,
      calendarCursorDay: jumpDay ?? state.calendarCursorDay,
      selectedDayIndex: jumpDay ?? state.selectedDayIndex,
      clearSelectedBar: jumpDay != null,
    );
    return null;
  }

  void setPlannerSubTab(PlannerSubTab sub) =>
      state = state.copyWith(plannerSubTab: sub);

  /// 기록 칸에 들어가기 전 마지막 측정 칸(기록에서 돌아갈 곳)
  TrackerSubTab _lastMeasureTab = .pomo;

  /// 트래커 칸 바꾸기. 막히면([AppState.trackerNavBlock]) 그대로 두고 이유를 돌려준다.
  TrackerBlock? setTrackerSubTab(TrackerSubTab sub) {
    final block = state.trackerNavBlock(sub);
    if (block != null) return block;
    if (state.trackerSubTab != .log) _lastMeasureTab = state.trackerSubTab;
    state = state.copyWith(trackerSubTab: sub);
    return null;
  }

  /// 기록 칸에서 돌아가기: 측정 중이면 측정 칸, 아니면 마지막으로 보던 칸
  void leaveTrackerLog() {
    final target = state.measuringTab ?? _lastMeasureTab;
    state = state.copyWith(trackerSubTab: target);
  }

  void setAnalysisSubTab(AnalysisSubTab sub) =>
      state = state.copyWith(analysisSubTab: sub);

  void setReminderBranch(ReminderBranch branch) =>
      state = state.copyWith(reminderBranch: branch);

  void setReminderReviewKind(ReviewKind kind) =>
      state = state.copyWith(reminderReviewKind: kind);

  /// 서랍 접기·펼치기. [compact]면 가로 폰 서랍(저장 안 함).
  void toggleRailCollapsed({bool compact = false}) {
    if (compact) {
      state = state.copyWith(railCollapsedCompact: !state.railCollapsedCompact);
      return;
    }
    state = state.copyWith(railCollapsed: !state.railCollapsed);
    _persist();
  }

  void togglePinnedPlannerMain() {
    final current = state.plannerSubTab == .areas ? 'areas' : 'planner';
    state = state.copyWith(pinnedPlannerMain: current);
    _persist();
  }

  void setThemeSetting(ThemeSetting setting) {
    state = state.copyWith(themeSetting: setting);
    _persist();
  }

  /// 확인 항목의 사유 입력을 플래너에서 열어 달라고 요청한다(플래너 캘린더로 이동).
  LeaveBlock? requestCheckReason(String checkId) {
    final block = navigateTo(mainTab: .planner, plannerSub: .planner);
    if (block != null) return block;
    state = state.copyWith(pendingReasonCheckId: checkId);
    return null;
  }

  /// 플래너가 사유 입력 요청을 받았으면 비운다.
  void clearCheckReasonRequest() {
    if (state.pendingReasonCheckId == null) return;
    state = state.copyWith(clearPendingReasonCheckId: true);
  }

  void setSettingsAnchor(String? anchor) {
    if (anchor == null) {
      state = state.copyWith(clearSettingsAnchor: true);
    } else {
      state = state.copyWith(settingsAnchor: anchor);
    }
  }

  /// 하루 시작 시각 바꾸기: 지금까지 쓰던 값은 이력에 남겨 지난 기록의 날짜가
  /// 바뀌지 않게 하고, 오늘을 새 값으로 다시 센다.
  void _setDayStart(String value) {
    if (value == state.dayStartTime) return;
    final now = _actionNow();
    state = state
        .copyWith(
          dayStartTime: value,
          pastDayStarts: [
            ...state.pastDayStarts,
            DayStartSpan(untilMs: now, value: state.dayStartTime),
          ],
        )
        .withTimedBarDays();
    _tick(force: true);
  }

  void updateGeneralPlannerSettings({
    int? weekStartDay,
    String? dayStartTime,
    bool? pushReview,
    bool? pushRoutine,
  }) {
    assert(
      dayStartTime == null || StudyDateUtils.isClockHm(dayStartTime),
      '하루 시작 시각은 HH:MM: $dayStartTime',
    );
    if (dayStartTime != null) _setDayStart(dayStartTime);
    state = state.copyWith(
      weekStartDay: weekStartDay,
      pushReviewEnabled: pushReview,
      pushRoutineEnabled: pushRoutine,
    );
    _persist();
  }

  /// 빨간 날 표시(플래너 디자인 설정)
  void setRedDays(RedDaySettings value) {
    if (value == state.redDays) return;
    state = state.copyWith(redDays: value);
    _persist();
  }

  /// 반복 일정 넣기·고치기(같은 id면 그 자리에서 바꿈)
  /// 날짜 항목 넣기·고치기(같은 id면 그 자리에서 바꿈)
  void saveDateItem(DateItem e) {
    final list = [...state.dateItems];
    final i = list.indexWhere((x) => x.id == e.id);
    if (i < 0) {
      list.add(e);
    } else {
      list[i] = e;
    }
    state = state.copyWith(dateItems: list);
    _persist();
  }

  void deleteDateItem(String id) {
    state = state.copyWith(
      dateItems: [
        for (final x in state.dateItems)
          if (x.id != id) x,
      ],
    );
    _persist();
  }

  /// D-day 넣기·고치기(같은 id면 그 자리에서 바꿈)
  void saveDDay(DDay d) {
    final list = [...state.ddays];
    final i = list.indexWhere((x) => x.id == d.id);
    if (i < 0) {
      list.add(d);
    } else {
      list[i] = d;
    }
    state = state.copyWith(ddays: list);
    _persist();
  }

  void deleteDDay(String id) {
    state = state.copyWith(
      ddays: [
        for (final x in state.ddays)
          if (x.id != id) x,
      ],
    );
    _persist();
  }

  // ──────────────────── 대시보드 설정 · 위젯 동작 ────────────────────

  void updateMotivationBand({bool? visible, String? quote}) {
    state = state.copyWith(
      showMotivationBand: visible,
      motivationQuote: quote == null ? null : limitLines(quote),
    );
    _persist();
  }

  void setDashboardWidgets(List<String> items) {
    state = state.copyWith(dashboardWidgets: items);
    _persist();
  }

  void setDashboardWidgetPeriod(String widgetId, String periodKey) {
    state = state.copyWith(
      dashboardPeriods: {...state.dashboardPeriods, widgetId: periodKey},
    );
    _persist();
  }

  void setDashboardWidgetCompare(String widgetId, DashCompare compare) {
    state = state.copyWith(
      dashboardCompare: {...state.dashboardCompare, widgetId: compare.key},
    );
    _persist();
  }

  /// 플래너로 옮기며 [request]를 연다(계획 입력은 지금 플래너 칸 위에, 닫으면
  /// 연 탭으로 돌아감. 영역 요청은 영역 관리 칸). 메인 탭이 막히면 그대로
  /// 두고 이유를 돌려준다.
  LeaveBlock? requestPlanner(PlannerRequest request) {
    final from = state.mainTab;
    final block = navigateTo(
      mainTab: .planner,
      plannerSub: switch (request) {
        PlanInputRequest() => null,
        AreaFocusRequest() || AreaAddRequest() => .areas,
      },
    );
    if (block != null) return block;
    if (request case PlanInputRequest(
      :final laneId,
      returnTo: null,
    ) when from != .planner) {
      request = PlanInputRequest(laneId, returnTo: from);
    }
    if (request case AreaFocusRequest(:final areaId)) setGoalGraphArea(areaId);
    state = state.copyWith(plannerRequest: request);
    return null;
  }

  /// 트래커 기록 칸으로 옮겨 하루 [day]의 기록 목록을 보인다(대시보드 '오늘
  /// 공부 시간', issues_1208b AU). 메인 탭이 막히면 그대로 두고 이유를
  /// 돌려준다. 측정 중이라 기록 칸으로 못 가면 요청을 두지 않는다.
  LeaveBlock? openTrackerLogDay(int day) {
    final block = navigateTo(mainTab: .tracker, trackerSub: .log);
    if (block != null) return block;
    if (state.trackerSubTab == .log) {
      state = state.copyWith(trackerLogFocusDay: day);
    }
    return null;
  }

  /// 받은 트래커 기록 하루 요청을 비운다
  void clearTrackerLogFocus() {
    if (state.trackerLogFocusDay == null) return;
    state = state.copyWith(clearTrackerLogFocusDay: true);
  }

  /// 받은 플래너 요청을 비운다
  void clearPlannerRequest() {
    if (state.plannerRequest == null) return;
    state = state.copyWith(clearPlannerRequest: true);
  }

  // ──────────────────── 노드 · 영역 관리 · 타이머 값 상속 ────────────────────

  void incrementGoalNodeProgress(String nodeId) {
    final node = state.goalNodes[nodeId];
    if (node == null || node.isExternal) return;
    final nextDone = (node.done + 1).clamp(0, node.total);
    state = state.copyWith(
      goalNodes: {
        ...state.goalNodes,
        nodeId: node.copyWith(done: nextDone),
      },
    );
    _persist();
  }

  void toggleGoalNodeCompleted(String nodeId) {
    final node = state.goalNodes[nodeId];
    if (node == null || !node.isProgressFull) return;
    state = state.copyWith(
      goalNodes: {
        ...state.goalNodes,
        nodeId: node.copyWith(completed: !node.completed),
      },
    );
    _persist();
  }

  /// 처음 사용 안내 [id]를 본 것으로(끝까지 봤거나 건너뜀, issues_1208 O-9)
  void markCoachmarkSeen(String id) {
    if (state.seenCoachmarks.contains(id)) return;
    state = state.copyWith(seenCoachmarks: [...state.seenCoachmarks, id]);
    _persist();
  }

  /// 처음 사용 안내 [id]를 다시 보게(? 도움말의 안내 다시 보기)
  void replayCoachmark(String id) {
    if (!state.seenCoachmarks.contains(id)) return;
    state = state.copyWith(
      seenCoachmarks: [
        for (final s in state.seenCoachmarks)
          if (s != id) s,
      ],
    );
    _persist();
  }

  /// 목표 그래프에 보일 영역을 [rootId]로(issues_1208 O-4)
  void setGoalGraphArea(String rootId) {
    final root = state.tree.nodeOf(rootId);
    assert(root != null && root.parentId == null, '영역(루트)이 아님: $rootId');
    if (root == null || state.goalGraphAreaId == rootId) return;
    state = state.copyWith(goalGraphAreaId: rootId);
    _persist();
  }

  void addGoalNodeExplain(String nodeId, String note) {
    final trimmed = note.trim();
    if (trimmed.isEmpty) return;
    final node = state.goalNodes[nodeId];
    if (node == null) return;
    state = state.copyWith(
      goalNodes: {
        ...state.goalNodes,
        nodeId: node.copyWith(notes: [...node.notes, trimmed]),
      },
    );
    _persist();
  }

  /// [parentId] 바로 아래에 [name] 노드를 만들고 id를 돌려준다(깊이 상관없음).
  /// [parentId]가 null이면 영역(루트). 같은 부모 아래 같은 이름이 있으면 그
  /// 노드를 돌려준다. 루트가 아니면 플래너 줄도 만든다(색은 가장 가까운 위
  /// 줄의 색, 없으면 영역 색). [colorHex]를 주면 영역은 그 색, 줄은 따로 정한
  /// 색(영역 색을 따라가지 않음)이 된다.
  String addNode({String? parentId, required String name, String? colorHex}) {
    final n = name.trim();
    assert(n.isNotEmpty, '노드 이름이 비어 있음');
    final tree = state.tree;
    assert(parentId == null || tree.contains(parentId), '없는 부모: $parentId');
    final same = tree.allKidsOf(parentId).where((k) => k.name == n).firstOrNull;
    if (same != null) return same.id;
    final id = parentId == null ? TreeNode.rootIdOf(n) : newId('n');
    final order = tree
        .allKidsOf(parentId)
        .fold(-1, (m, k) => math.max(m, k.order));
    // 새 노드는 머리줄에 보인다(예전처럼 새 대상마다 열이 생김). 끄는 것은
    // 플래너 디자인 설정에서.
    final node = TreeNode(
      id: id,
      parentId: parentId,
      name: n,
      createdAtMs: _actionNow(),
      order: order + 1,
      inHeader: parentId != null,
      colorHex: parentId == null ? colorHex : null,
    );
    var lanes = state.lanes;
    if (parentId != null) {
      final up = tree.ancestors(parentId);
      final laneById = {for (final l in state.lanes) l.id: l};
      // 따로 정하지 않으면 가장 가까운 위 줄을 따른다(위 줄이 따로 정한
      // 색이면 그 색을 물려받은 것도 따로 정한 색)
      final upLane = [
        for (final a in up.reversed) laneById[a.id],
      ].nonNulls.firstOrNull;
      final color =
          colorHex ??
          upLane?.colorHex ??
          up.first.colorHex ??
          LaneTarget.fallbackColorHex;
      lanes = [
        ...lanes,
        LaneTarget(
          id: id,
          shortLabel: n,
          colorHex: color,
          ownColor: colorHex != null || (upLane?.ownColor ?? false),
        ),
      ];
    }
    state = state.copyWith(nodes: [...state.nodes, node], lanes: lanes);
    _syncExpiry(); // 만료된 상위 아래면 함께 만료
    _persist();
    return id;
  }

  // ── 노드 만료·삭제 (issues_1208 N) ──

  /// 기간이 끝난 노드를 자동 만료로, 기간을 늘린 노드는 다시 살린다. 측정
  /// 중인 노드가 만료되면 그 시각에 측정을 멈추고 저장한다. 고른 대상이
  /// 만료되면 비운다.
  void _syncExpiry() {
    final nodes = syncAutoExpiry(
      state.tree,
      state.nowEpochMs,
      state.dayStartMsOf,
    );
    if (identical(nodes, state.nodes)) return;
    _applyNodeLifecycle(nodes);
  }

  void _applyNodeLifecycle(List<TreeNode> nodes) {
    state = state.copyWith(nodes: nodes);
    final tree = state.tree;
    final target = tree.nodeOf(state.trackerTarget?.nodeId);
    if (target != null && target.isExpired) {
      if (state.activeRun != null && state.pendingStopResult == null) {
        _stopRunAt(target.expiredAtMs!);
      }
      if (state.activeRun == null) {
        state = state.copyWith(clearTrackerTarget: true);
      }
    }
    _persist();
  }

  /// 측정을 [atMs]에 멈추고 결과 창 없이 기록으로 저장한다(재던 노드가
  /// 만료됨). 그 시각보다 늦게 연 구간은 연 때 닫는다(길이 0, 저장 안 됨).
  void _stopRunAt(int atMs) {
    final run = state.activeRun;
    if (run == null) return;
    final open = run.openSegStart;
    final endMs = run.paused
        ? (run.pausedAtMs ?? atMs)
        : math.max(atMs, open ?? atMs);
    final segments = _closedSegments(run, endMs);
    final shift = state.measureClock?.shiftToWallAt(AppClock.read()) ?? 0;
    state = state.copyWith(
      isTimerFullscreen: false,
      isFullscreenRotated: false,
      clearMeasureClock: true,
      pendingStopResult: StopResultPayload(
        startMs: run.startMs,
        endMs: endMs,
        totalSeconds: segments.fold<double>(0, (a, s) => a + s.seconds),
        pauses: run.pauses,
        target: state.trackerTarget,
        laps: run.laps,
        sessionId: run.sessionId,
        segments: segments,
      ).shifted(shift),
    );
    finalizeStopResult(registerToPlanner: false);
  }

  /// 직접 만료: 지금 시각으로 [nodeId]와 살아 있는 하위를 만료한다.
  ExpireBlock? expireNodeNow(String nodeId) {
    final (nodes, block) = expireNode(state.tree, nodeId, _actionNow());
    if (nodes == null) return block;
    _applyNodeLifecycle(nodes);
    return null;
  }

  /// 숨기기([hide])·숨김 풀기. 숨긴 노드와 그 하위는 고르기 목록에서 빠지고,
  /// 보기에서는 지금 뒤의 날부터 빠진다. 계획·기록은 그대로 남는다.
  void setNodeHidden(String nodeId, bool hide) {
    final n = state.tree.nodeOf(nodeId);
    if (n == null || n.hidden == hide) return;
    final at = hide ? _actionNow() : null;
    state = state.copyWith(
      nodes: [
        for (final x in state.tree.nodes) x.id == nodeId ? x.withHidden(at) : x,
      ],
    );
    _persist();
  }

  /// 만료 되돌리기. 되돌린 뒤에도 기간이 지난 하위는 다시 자동 만료된다.
  RestoreBlock? restoreExpiredNode(String nodeId) {
    final (nodes, block) = restoreNode(state.tree, nodeId);
    if (nodes == null) return block;
    state = state.copyWith(nodes: nodes);
    _syncExpiry();
    _persist();
    return null;
  }

  /// 노드 삭제: [nodeId]와 하위, 그 노드들의 계획(계획 막대·일정 블록과 거기
  /// 달린 확인 필요)과 기록(타이머·플래너 기록)을 모두 지운다. 그 노드를
  /// 가리키던 다른 데이터(복습·시험 과목의 대상, 줄, 접힘·칸 수, 우선순위
  /// 순서, 노드 연결)는 연결만 끊는다. 측정이 그 노드를 쟀으면 막는다.
  NodeDeleteBlock? deleteNode(String nodeId) {
    final st = state;
    final root = st.tree.nodeOf(nodeId);
    if (root == null) return .missing;
    final ids = st.subtreeIds(nodeId);
    if (st.measuresAny(ids)) return .measuring;
    final areaKey = root.isRoot ? InfiniteHeader.foldKey(root) : null;
    // 머리줄 키('N:<id>', 'L:<id>' …)와 줄 id 키
    bool keyGone(String k) =>
        ids.contains(k) ||
        k == areaKey ||
        (k.length > 2 && k[1] == ':' && ids.contains(k.substring(2)));
    final plans = {
      for (final b in st.bars)
        if (ids.contains(b.laneId)) b.id,
      for (final b in st.schedules)
        if (ids.contains(b.laneId)) b.id,
    };
    final logs = {
      for (final l in st.trackerLogs)
        if (ids.contains(l.nodeId)) l.id,
    };
    String? keep(String? id) => ids.contains(id) ? null : id;
    state = st.copyWith(
      nodes: [
        for (final n in st.nodes)
          if (!ids.contains(n.id)) n,
      ],
      lanes: [
        for (final l in st.lanes)
          if (!ids.contains(l.id)) l,
      ],
      bars: [
        for (final b in st.bars)
          if (!plans.contains(b.id)) b,
      ],
      schedules: [
        for (final b in st.schedules)
          if (!plans.contains(b.id)) b,
      ],
      plannerRecords: [
        for (final r in st.plannerRecords)
          if (!ids.contains(r.laneId)) r,
      ],
      checks: [
        for (final c in st.checks)
          if (!ids.contains(c.laneId) && !plans.contains(c.planId)) c,
      ],
      trackerLogs: [
        for (final l in st.trackerLogs)
          if (!logs.contains(l.id)) l,
      ],
      reviews: [
        for (final r in st.reviews)
          ids.contains(r.laneId)
              ? ReviewEntry(
                  id: r.id,
                  title: r.title,
                  stage: r.stage,
                  dueDay: r.dueDay,
                  postponements: r.postponements,
                  status: r.status,
                  customIntervals: r.customIntervals,
                )
              : r,
      ],
      examTemplates: [
        for (final t in st.examTemplates)
          t.items.any((i) => ids.contains(i.laneId))
              ? ExamTemplate(
                  id: t.id,
                  name: t.name,
                  kind: t.kind,
                  area: t.area,
                  items: [
                    for (final i in t.items)
                      ExamStepItem(
                        subjectName: i.subjectName,
                        minutes: i.minutes,
                        laneId: keep(i.laneId),
                        breakMinutes: i.breakMinutes,
                        breakLabel: i.breakLabel,
                      ),
                  ],
                )
              : t,
      ],
      nodeLinks: [
        for (final l in st.nodeLinks)
          if (!ids.contains(l.a) && !ids.contains(l.b)) l,
      ],
      periodPriorities: [
        for (final p in st.periodPriorities)
          p.copyWith(
            areaOrder: [
              for (final a in p.areaOrder)
                if (!ids.contains(a)) a,
            ],
            innerLaneOrder: {
              for (final e in p.innerLaneOrder.entries)
                if (!ids.contains(e.key))
                  e.key: [
                    for (final x in e.value)
                      if (!ids.contains(x)) x,
                  ],
            },
          ),
      ],
      collapsedColumns: {
        for (final e in st.collapsedColumns.entries)
          if (!keyGone(e.key)) e.key: e.value,
      },
      laneCells: {
        for (final e in st.laneCells.entries)
          if (!keyGone(e.key)) e.key: e.value,
      },
      ganttOpen: {
        for (final g in st.ganttOpen)
          if (!ids.contains(g)) g,
      },
      clearTrackerTarget: ids.contains(st.trackerTarget?.nodeId),
      clearSelectedBar: plans.contains(st.selectedBarId),
      clearSelectedHeader:
          st.selectedHeaderKey != null && keyGone(st.selectedHeaderKey!),
    );
    _persist();
    return null;
  }

  /// ∞ 보기 머리줄에 노드 보이기(issues_1208 L-1). 영역(루트)은 늘 1행이라
  /// 바꾸지 않는다.
  void setNodeInHeader(String nodeId, bool show) {
    final n = state.tree.nodeOf(nodeId);
    assert(n != null, '없는 노드: $nodeId');
    if (n == null || n.isRoot || n.inHeader == show) return;
    state = state.copyWith(
      nodes: [
        for (final x in state.nodes)
          x.id == nodeId ? x.copyWith(inHeader: show) : x,
      ],
    );
    _persist();
  }

  // ── 1층 노드 기간 (목업 PeriodBox) ──

  /// 노드 자기 기간을 [wanted]로(null이면 지워 상위를 따르거나 무기한).
  /// 상위 기간을 넘으면 바꾸지 않고 [PeriodExceedsParent]를 돌려준다.
  PeriodChange setNodePeriod(String nodeId, NodePeriod? wanted) {
    final r = state.tree.setPeriod(nodeId, wanted);
    if (r is PeriodApplied) {
      state = state.copyWith(nodes: r.nodes);
      _syncExpiry();
      _persist();
    }
    return r;
  }

  /// 상위까지 늘리기
  void widenNodePeriodToFit(String nodeId, NodePeriod wanted) {
    state = state.copyWith(nodes: state.tree.widenAncestors(nodeId, wanted));
    _syncExpiry();
    _persist();
  }

  /// 상위 기간 안으로 맞추기
  void clampNodePeriodToParent(String nodeId, NodePeriod wanted) {
    state = state.copyWith(nodes: state.tree.clampToParent(nodeId, wanted));
    _syncExpiry();
    _persist();
  }

  /// 구조 편집에서 영역을 끌어 순서 바꾸기([AppState.areaRootsAt] 기준 위치).
  /// 오늘 걸친 기간 우선순위 규칙이 있으면 그 규칙에, 없으면 트리 루트 순서에.
  void reorderAreaPriorityInCurrentPeriod(int oldIndex, int newIndex) {
    final ids = [for (final r in state.areaRootsAt(state.todayIndex)) r.id];
    if (oldIndex < 0 || oldIndex >= ids.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    ids.insert(newIndex.clamp(0, ids.length - 1), ids.removeAt(oldIndex));

    final rule = state.priorityAtDay(state.todayIndex);
    if (rule != null) {
      state = state.copyWith(
        periodPriorities: [
          for (final p in state.periodPriorities)
            p.id == rule.id ? p.copyWith(areaOrder: ids) : p,
        ],
      );
    } else {
      state = state.copyWith(nodes: state.tree.withKidsOrder(null, ids));
    }
    _persist();
  }

  /// 구조 편집: [parentId] 아래 하위 순서 바꾸기(영역 루트는
  /// [reorderAreaPriorityInCurrentPeriod])
  void reorderTreeKids(String parentId, int oldIndex, int newIndex) {
    state = state.copyWith(
      nodes: state.tree.reorderKids(parentId, oldIndex, newIndex),
    );
    _persist();
  }

  /// 구조 편집: [nodeId]를 [newParentId] 아래로 옮긴다(재분류)
  NodeMove moveTreeNode(String nodeId, String newParentId) {
    final r = state.tree.moveUnder(nodeId, newParentId);
    if (r case NodeMoved(:final nodes)) {
      state = state.copyWith(nodes: nodes);
      _syncExpiry();
      _persist();
    }
    return r;
  }

  /// 노드 [nodeId]의 타이머 시간을 직접 정함(직접 고치지 않은 자손은 이 값을 따름)
  void setNodeTimer({
    required String nodeId,
    required int focusMin,
    required int breakMin,
  }) {
    final timer = NodeTimer(
      focusMin: focusMin.clamp(
        AppState.focusMinRange.min,
        AppState.focusMinRange.max,
      ),
      breakMin: breakMin.clamp(
        AppState.breakMinRange.min,
        AppState.breakMinRange.max,
      ),
    );
    state = state.copyWith(
      nodes: [
        for (final n in state.nodes)
          n.id == nodeId ? n.copyWith(timer: timer) : n,
      ],
    );
    _persist();
  }

  /// 노드 [nodeId]가 다시 부모 값(없으면 설정 기본값)을 따르게
  void resetNodeTimer(String nodeId) {
    state = state.copyWith(
      nodes: [
        for (final n in state.nodes)
          n.id == nodeId ? n.copyWith(clearTimer: true) : n,
      ],
    );
    _persist();
  }

  // ──────────────────── 타임 트래커 동작 ────────────────────

  /// 포모도로 칸 보기(원판 | 카운트다운). 같은 측정의 보기라 측정 중에도 바꾼다.
  void setPomoView(PomoView view) {
    if (state.pomoView == view) return;
    state = state.copyWith(pomoView: view);
    _persist();
  }

  /// 포모도로 휴식 켬·끔. 측정 중에는 바꾸지 않는다(구간 계산이 달라짐).
  void setPomoBreak(bool on) {
    if (state.activeRun != null) return;
    state = state.copyWith(pomoBreak: on);
    _persist();
  }

  /// 시험 칸 시계 보기(막대 | 원). 보기만 바뀌어 시험 중에도 바꾼다.
  void setExamView(ExamView view) {
    if (state.examView == view) return;
    state = state.copyWith(examView: view);
    _persist();
  }

  void setNumberSkin(NumberSkin skin) {
    state = state.copyWith(numberSkin: skin);
    _persist();
  }

  void setTrackerTarget(TrackerTarget? target) {
    if (state.activeRun != null) return;
    // 만료된 노드는 측정 대상이 될 수 없다(issues_1208 N-2)
    if (target?.nodeId case final id?
        when id.isNotEmpty && !state.isPickableNode(id)) {
      return;
    }
    if (target == null) {
      state = state.copyWith(clearTrackerTarget: true);
    } else {
      state = state.copyWith(trackerTarget: target);
    }
    _persist();
  }

  void updateTimerSettings({
    int? focusMin,
    int? breakMin,
    bool? pomoBreak,
    String? pomoColorId,
    bool? auraEnabled,
    bool? keepScreenAwake,
    bool? confirmTargetMove,
    NumberSkin? skin,
    TrackerStartMode? startMode,
  }) {
    state = state.copyWith(
      trackerStartMode: startMode,
      defaultFocusMin: focusMin?.clamp(
        AppState.focusMinRange.min,
        AppState.focusMinRange.max,
      ),
      defaultBreakMin: breakMin?.clamp(
        AppState.breakMinRange.min,
        AppState.breakMinRange.max,
      ),
      pomoBreak: pomoBreak,
      pomoColorId: pomoColorId,
      pomoAuraEnabled: auraEnabled,
      keepScreenAwake: keepScreenAwake,
      confirmTargetMove: confirmTargetMove,
      numberSkin: skin,
    );
    _persist();
  }

  /// 새 색 쌍을 만들고 바로 고른다. 만든 쌍을 돌려준다.
  PomodoroColorPair addPomoPair({
    required String name,
    required Color main,
    required Color sub,
  }) {
    final pair = PomodoroColorPair(
      id: newId('pc'),
      name: name.trim(),
      main: main,
      sub: sub,
    );
    state = state.copyWith(
      customPomoPairs: [...state.customPomoPairs, pair],
      pomoColorId: pair.id,
    );
    _persist();
    return pair;
  }

  /// 직접 만든 색 쌍 고치기 (기본 프리셋은 바꾸지 않음)
  void updatePomoPair(
    String id, {
    required String name,
    required Color main,
    required Color sub,
  }) {
    state = state.copyWith(
      customPomoPairs: [
        for (final p in state.customPomoPairs)
          p.id == id ? p.copyWith(name: name.trim(), main: main, sub: sub) : p,
      ],
    );
    _persist();
  }

  /// 직접 만든 색 쌍 지우기. 쓰던 쌍이면 토마토로.
  void deletePomoPair(String id) {
    state = state.copyWith(
      customPomoPairs: state.customPomoPairs.where((p) => p.id != id).toList(),
      pomoColorId: state.pomoColorId == id
          ? PomodoroColorPair.builtIns.first.id
          : state.pomoColorId,
    );
    _persist();
  }

  void setTimerFullscreen(bool fullscreen) {
    state = state.copyWith(
      isTimerFullscreen: fullscreen,
      isFullscreenRotated: fullscreen ? state.isFullscreenRotated : false,
    );
  }

  void toggleFullscreenRotation() {
    state = state.copyWith(isFullscreenRotated: !state.isFullscreenRotated);
  }

  /// 지금 칸에서 측정 시작, 측정 중이면 일시정지·다시 시작.
  /// 새로 시작할 수 없으면([AppState.startBlock]) 상태를 두고 이유를 돌려준다.
  TrackerBlock? startOrTogglePauseTimer() {
    // 결과 창 처리 중에는 멈춘 측정(activeRun이 아직 남아 있음)도 건드리지 않는다
    if (state.pendingStopResult != null) return .pendingResult;
    final now = _actionNow();
    final run = state.activeRun;
    if (run == null) {
      final block = state.startBlock;
      if (block != null) return block;
      // 시작한 칸에 측정이 묶인다. 포모도로·스톱워치 칸에서만 부른다.
      final kind = switch (state.trackerSubTab) {
        .stopwatch => TimerKind.stopwatch,
        .pomo => TimerKind.pomo,
        .exam || .log => throw StateError(
          '일반 타이머는 포모도로·스톱워치 칸에서만 시작한다: ${state.trackerSubTab}',
        ),
      };
      _beginRun(kind);
    } else if (run.paused) {
      // 다시 시작: 같은 노드로 새 구간. 측정 시각은 단조 시계라 뒤로 가지
      // 않지만, 기기를 다시 켜 벽시계로 이어진 경우 시각이 뒤로 갔으면 쉰
      // 시간을 알 수 없으므로 0으로 본다.
      final addedPause = math.max(0, now - (run.pausedAtMs ?? now));
      state = state.copyWith(
        activeRun: run.copyWith(
          paused: false,
          pauseAccMs: run.pauseAccMs + addedPause,
          segStartMs: now,
        ),
      );
    } else {
      // 일시정지: 열린 구간을 닫는다
      state = state.copyWith(
        activeRun: run.copyWith(
          paused: true,
          pausedAtMs: now,
          pauses: run.pauses + 1,
          segments: _closedSegments(run, now),
          clearSegStart: true,
        ),
      );
    }
    _persist();
    return null;
  }

  /// 지금 대상으로 새 측정 시작. 측정 시계를 지금 시계로 맞춘다. 집중·휴식
  /// 시간은 지금 노드 기준으로 정해 세션 끝까지 그대로.
  void _beginRun(TimerKind kind) {
    final clock = MeasureClock.startAt(AppClock.read());
    final now = clock.anchor.wallMs;
    final nodeId = state.trackerTarget?.nodeId;
    final (f, b, _) = const TimerService().resolveFocusBreak(
      nodeId: nodeId,
      tree: state.tree,
      defaultFocusMin: state.defaultFocusMin,
      defaultBreakMin: state.defaultBreakMin,
    );
    state = state.copyWith(
      measureClock: clock,
      nowEpochMs: now,
      todayIndex: StudyDateUtils.dayIndexFromEpochMs(
        now,
        dayStart: state.dayStartTime,
      ),
      activeRun: ActiveTimerRun(
        startMs: now,
        kind: kind,
        segStartMs: now,
        focusMin: f,
        breakMin: b,
      ),
    );
  }

  /// 지금 재던 노드의 열린 구간을 [atMs]에 닫은 구간 목록
  List<TimerSegment> _closedSegments(ActiveTimerRun run, int atMs) =>
      state.closedSegmentsOf(run, atMs);

  /// 모두 멈추기(뼈대 (최신):299): 측정을 끝내고 결과 창으로. [at]이 있으면
  /// 그때 멈춘 것으로(상태 표시줄의 종료, 뼈대 (최신):189).
  void stopActiveTimer({ClockStamp? at}) {
    final now = at == null ? _actionNow() : _nowAt(at);
    final run = state.activeRun;
    if (run == null) return;
    final endMs = run.paused ? (run.pausedAtMs ?? now) : now;
    final segments = _closedSegments(run, endMs);
    // 공부한 시간 = 구간의 합(일시정지·포모도로 휴식은 빠짐)
    final totalSec = segments.fold<double>(0, (a, s) => a + s.seconds);
    final shift =
        state.measureClock?.shiftToWallAt(at ?? AppClock.read()) ?? 0;

    state = state.copyWith(
      isTimerFullscreen: false,
      isFullscreenRotated: false,
      clearMeasureClock: true,
      activeRun: run.copyWith(
        paused: true,
        pausedAtMs: endMs,
        segments: segments,
        clearSegStart: true,
      ),
      pendingStopResult: StopResultPayload(
        startMs: run.startMs,
        endMs: endMs,
        totalSeconds: totalSec,
        pauses: run.pauses,
        target: state.trackerTarget,
        laps: run.laps,
        sessionId: run.sessionId,
        segments: segments,
      ).shifted(shift),
    );
    _persist();
  }

  /// 측정 중 재는 노드 바꾸기: 지금 구간을 닫고 [next]로 새 구간을 연다.
  /// 측정 중이 아니면 대상만 바꾼다.
  void moveActiveTarget(TrackerTarget next) {
    if (next.nodeId case final id?
        when id.isNotEmpty && !state.isPickableNode(id)) {
      return;
    }
    final run = state.activeRun;
    if (run == null) {
      setTrackerTarget(next);
      return;
    }
    if (state.pendingStopResult != null) return;
    final now = _actionNow();
    state = state.copyWith(
      trackerTarget: next,
      activeRun: run.paused
          ? run
          : run.copyWith(segments: _closedSegments(run, now), segStartMs: now),
    );
    _persist();
  }

  /// 계층 [nodeId]만 멈추기: 재는 노드를 그 위 계층으로 옮겨 계속 잰다.
  /// 지금 노드보다 위 계층이면 그 아래까지 함께 빠진다. 루트면 모두 멈춘다.
  void stopLevel(String nodeId) {
    final run = state.activeRun;
    if (run == null) return;
    final node = state.tree.nodeOf(nodeId);
    if (node == null || node.isRoot) {
      stopActiveTimer();
      return;
    }
    moveActiveTarget(TrackerTarget(nodeId: node.parentId));
  }

  /// 이번 세션에서 [nodeId]와 그 자손을 잰 시간(지금 열린 구간 포함)
  double sessionSecondsUnder(String nodeId) {
    return secondsUnder(state.tree, state.liveSegments, nodeId);
  }

  /// 스톱워치 구간 끊기: 측정 시작부터 지금까지를 '구간 N'으로.
  /// 일시정지 중이거나 스톱워치 측정이 아니면 아무것도 안 한다.
  void recordStopwatchLap() {
    final now = _actionNow();
    final run = state.activeRun;
    if (run == null || run.paused || run.kind != .stopwatch) return;
    final lap = LapRecord(
      name: '구간 ${run.laps.length + 1}',
      elapsedSeconds: run.elapsedSecondsAt(now),
    );
    state = state.copyWith(activeRun: run.copyWith(laps: [...run.laps, lap]));
    _persist();
  }

  /// 스톱워치 구간이 무엇이었는지 적기
  void renameStopwatchLap(int index, String name) {
    final run = state.activeRun;
    if (run == null || index < 0 || index >= run.laps.length) return;
    final laps = [...run.laps];
    laps[index] = laps[index].copyWith(name: name);
    final res = state.pendingStopResult;
    state = state.copyWith(
      activeRun: run.copyWith(laps: laps),
      // 멈춘 뒤 결과 창이 떠 있을 때 고쳐도 기록에 들어가게
      pendingStopResult: res == null || res.isExam
          ? null
          : StopResultPayload(
              startMs: res.startMs,
              endMs: res.endMs,
              totalSeconds: res.totalSeconds,
              pauses: res.pauses,
              target: res.target,
              laps: laps,
              sessionId: res.sessionId,
              segments: res.segments,
            ),
    );
    _persist();
  }

  void finalizeStopResult({
    required bool registerToPlanner,
    TrackerTarget? chosenTarget,
  }) {
    final res = state.pendingStopResult;
    if (res == null) return;
    var logs = [...state.trackerLogs];

    if (res.isExam && res.examOutcomes != null) {
      final sid = newId('ex');
      int k = 0;
      for (final row in res.examOutcomes!) {
        if (!row.skipped && row.usedSeconds != null && row.usedSeconds! > 0) {
          k++;
          logs.add(
            TrackerLogEntry(
              id: '${sid}_$k',
              sessionId: sid,
              startMs: row.startMs ?? res.startMs,
              endMs:
                  (row.startMs ?? res.startMs) +
                  (row.usedSeconds! * 1000).round(),
              nodeId: row.laneId ?? chosenTarget?.nodeId ?? res.target?.nodeId,
              registered: registerToPlanner,
              kind: '시험',
              title: '${res.examName ?? '시험'} · ${row.subjectName}',
              isExam: true,
              laps: [
                for (final l in res.laps)
                  if (l.subject == row.subjectName) l,
              ],
            ),
          );
        }
      }
    } else {
      final sid = res.sessionId ?? newId('tl');
      var segs = [
        for (final s in res.segments)
          if (s.endMs > s.startMs) s,
      ];
      if (segs.isEmpty) {
        segs = [
          TimerSegment(
            nodeId: res.target?.nodeId,
            barId: res.target?.barId,
            startMs: res.startMs,
            endMs: res.endMs,
          ),
        ];
      }
      // 결과 창에서 고른 대상: 한 노드만 쟀으면 모든 구간을 그 노드로, 여러
      // 노드를 쟀으면 노드 없이 잰 구간에만 넣는다. 빈 대상은 고르지 않은 것.
      final chosen = chosenTarget?.hasAny == true ? chosenTarget : null;
      final measured = {for (final s in segs) s.nodeId}..remove(null);
      final retargetAll = measured.length <= 1;
      for (final (i, seg) in segs.indexed) {
        final retarget = chosen != null && (retargetAll || seg.nodeId == null);
        final nodeId = retarget ? chosen.nodeId : seg.nodeId;
        final barId = retarget ? chosen.barId : seg.barId;
        logs.add(
          TrackerLogEntry(
            id: segs.length == 1 ? sid : '${sid}_$i',
            sessionId: sid,
            startMs: seg.startMs,
            endMs: seg.endMs,
            nodeId: nodeId,
            barId: barId,
            registered: registerToPlanner && nodeId != null,
            kind: '일반',
            // 기록 제목: 그 구간에 연결한 계획 이름
            title: _barTitle(barId),
            laps: i == 0 ? res.laps : const [],
          ),
        );
      }
    }

    state = state.copyWith(
      trackerLogs: logs,
      clearPendingStopResult: true,
      clearActiveRun: true,
    );
    _persist();
  }

  /// 측정 취소: 지금 측정을 버린다(기록·결과 창 없음). 재는 대상은 그대로.
  void discardActiveTimer() {
    if (state.activeRun == null) return;
    state = state.copyWith(
      isTimerFullscreen: false,
      isFullscreenRotated: false,
      clearMeasureClock: true,
      clearPendingStopResult: true,
      clearActiveRun: true,
    );
    _persist();
  }

  void dismissStopResultWithoutSaving() {
    state = state.copyWith(clearPendingStopResult: true, clearActiveRun: true);
    _persist();
  }

  void editTrackerLog({
    required String logId,
    required int startMs,
    required int endMs,
  }) {
    if (endMs <= startMs) return;
    state = state.copyWith(
      trackerLogs: state.trackerLogs
          .map(
            (r) => r.id == logId
                ? r.copyWith(startMs: startMs, endMs: endMs, crashed: false)
                : r,
          )
          .toList(),
    );
    _persist();
  }

  void registerUnassignedTrackerLog({
    required String logId,
    required TrackerTarget target,
  }) {
    final linkedBar = target.barId != null
        ? state.bars.where((b) => b.id == target.barId).firstOrNull
        : null;
    // 한 번 측정(세션) 전체를 등록한다. 노드 없이 잰 구간에만 고른 노드를 넣는다.
    final sid = state.trackerLogs
        .where((r) => r.id == logId)
        .firstOrNull
        ?.sessionId;
    if (sid == null) return;
    state = state.copyWith(
      trackerLogs: [
        for (final r in state.trackerLogs)
          if (r.sessionId != sid)
            r
          else if (r.nodeId == null)
            TrackerLogEntry(
              id: r.id,
              sessionId: r.sessionId,
              startMs: r.startMs,
              endMs: r.endMs,
              nodeId: target.nodeId,
              barId: target.barId,
              registered: target.hasAny,
              kind: r.kind,
              title: linkedBar?.title ?? r.title,
              isExam: r.isExam,
              crashed: r.crashed,
              laps: r.laps,
            )
          else
            r.copyWith(registered: true, title: linkedBar?.title ?? r.title),
      ],
    );
    _persist();
  }

  // ──────────────────── 시험 타이머 동작 ────────────────────

  /// 시험 시작. 측정 중이면 막고 이유를 돌려준다.
  TrackerBlock? startExam(ExamTemplate tpl) {
    final block = state.startBlock;
    if (block != null) return block;
    final clock = MeasureClock.startAt(AppClock.read());
    final now = clock.anchor.wallMs;
    final outcomes = tpl.testOnlyItems
        .map(
          (i) => ExamOutcomeRow(
            subjectName: i.subjectName!,
            plannedMinutes: i.minutes,
            laneId: i.laneId,
          ),
        )
        .toList();
    state = state.copyWith(
      measureClock: clock,
      nowEpochMs: now,
      activeExamRun: ActiveExamRun(
        template: tpl,
        stepIndex: 0,
        stepStartMs: now,
        overallStartMs: now,
        outcomes: outcomes,
      ),
    );
    _persist();
    return null;
  }

  /// 시험 칸에서 템플릿 고르기(측정 중에는 바꾸지 않음)
  void selectExamTemplate(String id) {
    if (state.activeExamRun != null) return;
    state = state.copyWith(examTemplateId: id);
    _persist();
  }

  /// 시험 취소: 기록도 결과 창도 남기지 않는다.
  void discardExam() {
    if (state.activeExamRun == null) return;
    state = state.copyWith(
      isTimerFullscreen: false,
      isFullscreenRotated: false,
      clearMeasureClock: true,
      clearActiveExamRun: true,
    );
    _persist();
  }

  void recordExamLap() {
    // 먼저 지금으로 맞춘다(지난 경계가 있으면 넘긴 뒤의 단계에 찍힘)
    final now = _actionNow();
    final ex = state.activeExamRun;
    final tpl = state.activeExamTemplate;
    if (ex == null || tpl == null) return;
    final step = tpl.items[ex.stepIndex];
    if (!step.isTest) return;
    final lap = LapRecord(
      name: '랩 ${ex.laps.length + 1}',
      subject: step.subjectName!,
      elapsedSeconds: _examStepSeconds(ex, tpl, now),
    );
    state = state.copyWith(activeExamRun: ex.copyWith(laps: [...ex.laps, lap]));
    _persist();
  }

  void renameExamLap(int index, String name) {
    final ex = state.activeExamRun;
    if (ex == null || index < 0 || index >= ex.laps.length) return;
    final nextLaps = [...ex.laps];
    nextLaps[index] = nextLaps[index].copyWith(name: name);
    state = state.copyWith(activeExamRun: ex.copyWith(laps: nextLaps));
    _persist();
  }

  /// 지금 단계를 지금 끝내고 다음 단계로(과목 끝내기·건너뛰기·다음 시험 바로 시작)
  void advanceExamStep({required bool skipCurrentTest}) {
    _endExamStep(atMs: _actionNow(), skip: skipCurrentTest);
    _persist();
  }

  /// 시험 전체 멈추기: 지금 과목은 쓴 만큼 남기고 결과 창으로. [at]이
  /// 있으면 그때 멈춘 것으로(상태 표시줄의 종료).
  void stopEntireExam({ClockStamp? at}) {
    // 먼저 지금으로 맞춘다(그사이 시험이 끝났으면 이미 결과 창)
    final now = at == null ? _actionNow() : _nowAt(at);
    final ex = state.activeExamRun;
    final tpl = state.activeExamTemplate;
    if (ex == null || tpl == null) return;
    _finishExamRun(
      tpl,
      ex,
      _outcomesWithStepEnded(ex, tpl, atMs: now, skip: false),
      endMs: now,
      at: at,
    );
    _persist();
  }

  /// 시간이 다 된 단계를 그 경계 시각에 끝낸다. 앱이 쉬는 동안 여러 경계를
  /// 지났으면 경계마다 이어서 넘긴다(각 단계는 정해진 길이를 다 쓴 것으로).
  /// 넘길 것이 없으면 아무것도 바꾸지 않는다(여러 번 불러도 같음).
  void _catchUpExam(int nowMs) {
    var advanced = false;
    while (true) {
      final ex = state.activeExamRun;
      final tpl = state.activeExamTemplate;
      if (ex == null || tpl == null) break;
      final end = ex.stepEndMs(tpl);
      if (nowMs < end) break;
      _endExamStep(atMs: end, skip: false);
      advanced = true;
    }
    if (advanced) _persist();
  }

  /// 지금 단계를 [atMs]에 끝내고 다음 단계를 [atMs]에 시작한다.
  /// 마지막 단계였으면 결과 창으로.
  void _endExamStep({required int atMs, required bool skip}) {
    final ex = state.activeExamRun;
    final tpl = state.activeExamTemplate;
    if (ex == null || tpl == null) return;
    final outcomes = _outcomesWithStepEnded(ex, tpl, atMs: atMs, skip: skip);
    final next = ex.stepIndex + 1;
    if (next >= tpl.items.length) {
      _finishExamRun(tpl, ex, outcomes, endMs: atMs);
      return;
    }
    state = state.copyWith(
      activeExamRun: ex.copyWith(
        stepIndex: next,
        stepStartMs: atMs,
        outcomes: outcomes,
      ),
    );
  }

  /// 지금 단계에서 지난 시간(초). 단계 길이를 넘지 않는다.
  double _examStepSeconds(ActiveExamRun ex, ExamTemplate tpl, int atMs) {
    final maxSec = tpl.items[ex.stepIndex].durationMs / 1000.0;
    return ((atMs - ex.stepStartMs) / 1000.0).clamp(0.0, maxSec);
  }

  /// 지금 단계가 과목이면 그 과목 결과를 [atMs] 기준으로 채운 목록
  List<ExamOutcomeRow> _outcomesWithStepEnded(
    ActiveExamRun ex,
    ExamTemplate tpl, {
    required int atMs,
    required bool skip,
  }) {
    final step = tpl.items[ex.stepIndex];
    final order = tpl.testOrderAt(ex.stepIndex);
    if (!step.isTest || order < 0 || order >= ex.outcomes.length) {
      return ex.outcomes;
    }
    final used = _examStepSeconds(ex, tpl, atMs);
    return [
      for (final (i, o) in ex.outcomes.indexed)
        i == order
            ? o.copyWith(
                usedSeconds: skip ? null : math.max(1.0, used),
                skipped: skip,
                startMs: ex.stepStartMs,
              )
            : o,
    ];
  }

  void _finishExamRun(
    ExamTemplate tpl,
    ActiveExamRun ex,
    List<ExamOutcomeRow> outcomes, {
    required int endMs,
    ClockStamp? at,
  }) {
    final totalUsed = outcomes.fold<double>(
      0.0,
      (a, o) => a + (o.usedSeconds ?? 0.0),
    );
    final shift =
        state.measureClock?.shiftToWallAt(at ?? AppClock.read()) ?? 0;
    state = state.copyWith(
      isTimerFullscreen: false,
      isFullscreenRotated: false,
      clearMeasureClock: true,
      clearActiveExamRun: true,
      pendingStopResult: StopResultPayload(
        startMs: ex.overallStartMs,
        endMs: endMs,
        totalSeconds: totalUsed,
        target: TrackerTarget(nodeId: state.tree.rootNamed(tpl.area)?.id),
        examOutcomes: outcomes,
        laps: ex.laps,
        examName: tpl.name,
      ).shifted(shift),
    );
  }

  void addExamTemplate({
    required String name,
    required String area,
    required String laneId,
    required int minutes,
  }) {
    final tpl = ExamTemplate(
      id: newId('ex_tpl'),
      name: name.trim(),
      kind: ExamKind.single,
      area: area,
      items: [
        ExamStepItem(
          subjectName: name.trim(),
          minutes: minutes.clamp(5, 300),
          laneId: laneId,
        ),
      ],
    );
    state = state.copyWith(examTemplates: [...state.examTemplates, tpl]);
    _persist();
  }

  // ──────────────────── 플래너 · 보기 · ∞ 보기 동작 ────────────────────

  /// 플래너 보기 고르기(issues_1208 P). 단위는 그 보기가 마지막에 쓴 것.
  void setPlannerView(PlannerView view) {
    state = state.copyWith(plannerView: view);
    _persist();
  }

  /// 지금 보기의 연·월·주·일 단위. 보기마다 따로 기억한다.
  void setPlannerUnit(PlannerUnit unit) {
    state = switch (state.plannerView) {
      .infinite => state.copyWith(infiniteUnit: unit),
      .calendar => state.copyWith(calendarUnit: unit),
      .gantt => state.copyWith(ganttUnit: unit),
    };
    _persist();
  }

  /// 본문 화면으로 바로 가기(연 → 월, 월·주 → 일 등). 연·월·주·일 화면은
  /// 캘린더 보기의 그 단위다.
  void setCalendarViewMode(CalendarViewMode mode) {
    state = state.copyWith(
      plannerView: mode.view,
      calendarUnit: mode.calendarUnit,
    );
    _persist();
  }

  /// 주·일·월·간트: 계획·기록 보이기(issues_1208 F). 둘 다 끌 수 없다.
  void setCalendarShow(CalendarShow show) {
    state = state.copyWith(calendarShow: show);
    _persist();
  }

  /// 주·일: 계획·기록 겹쳐 보기(true) / 나란히(false)
  void setCalendarOverlay(bool overlay) {
    state = state.copyWith(calendarOverlay: overlay);
    _persist();
  }

  /// 간트: 노드 줄 펼치기·접기
  void toggleGanttOpen(String nodeId) {
    final open = {...state.ganttOpen};
    if (!open.remove(nodeId)) open.add(nodeId);
    state = state.copyWith(ganttOpen: open);
    _persist();
  }

  PlannerInputMode cyclePlannerInputMode() {
    final next = state.plannerInputMode.next;
    state = state.copyWith(plannerInputMode: next);
    return next;
  }

  void setCalendarCursorDay(int day) {
    state = state.copyWith(calendarCursorDay: day);
  }

  /// 오늘 버튼: 커서·선택을 오늘로. ∞ 보기는 [AppState.todayJumpSeq]가 바뀌면
  /// 오늘 줄을 목차 기준점(노란 점)으로 옮긴다.
  void jumpToToday() {
    state = state.copyWith(
      calendarCursorDay: state.todayIndex,
      selectedDayIndex: state.todayIndex,
      clearSelectedBar: true,
      todayJumpSeq: state.todayJumpSeq + 1,
    );
  }

  /// ∞ 보기 목차 기준점(노란 점)을 본문 [line]번째 가로 격자선으로
  void setInfiniteAnchorLine(int line) {
    final v = line < 0 ? 0 : line;
    if (v == state.infiniteAnchorLine) return;
    state = state.copyWith(infiniteAnchorLine: v);
    _persist();
  }

  void selectPlanBar(String? barId) {
    if (barId == null) {
      state = state.copyWith(clearSelectedBar: true);
    } else {
      state = state.copyWith(selectedBarId: barId, clearSelectedDay: true);
    }
  }

  void selectCalendarDay(int? day) {
    if (day == null) {
      state = state.copyWith(clearSelectedDay: true);
    } else {
      state = state.copyWith(selectedDayIndex: day, clearSelectedBar: true);
    }
  }

  void setInfiniteUnit(PlannerUnit unit) {
    state = state.copyWith(infiniteUnit: unit);
    _persist();
  }

  void stepInfiniteUnit(int delta) {
    const order = PlannerUnit.values;
    final idx = order.indexOf(state.infiniteUnit) + delta;
    if (idx >= 0 && idx < order.length) {
      setInfiniteUnit(order[idx]);
    }
  }

  void setBarPrecision(BarPrecision prec) {
    state = state.copyWith(barPrecision: prec);
    _persist();
  }

  void toggleInfiniteCalendarFold() {
    state = state.copyWith(infiniteCalExpanded: !state.infiniteCalExpanded);
    _persist();
  }

  /// ver.1.0.1 ∞ 보기 분류 머리 탭:
  /// - 첫 탭: 선택(하늘색 #7CC8F2 테두리)
  /// - 이미 선택된 것을 다시 탭: 가로로 접기/펼치기
  void tapInfiniteHeaderCell(String? headerKey) {
    if (headerKey == null) {
      state = state.copyWith(clearSelectedHeader: true);
      return;
    }
    if (state.selectedHeaderKey == headerKey) {
      // 영역('A:')·중간 노드('N:')는 하위 접기, 줄('L:')은 1칸 접기.
      toggleHeaderFold(headerKey);
    } else {
      state = state.copyWith(selectedHeaderKey: headerKey);
    }
  }

  /// ∞ 보기 머리 접기 키([InfiniteHeader.foldKey]·[InfiniteHeader.lineKey])를
  /// 접거나 편다. 접힘은 저장된다.
  void toggleHeaderFold(String key) {
    final cols = {...state.collapsedColumns};
    if (cols[key] == true) {
      cols.remove(key);
    } else {
      cols[key] = true;
    }
    state = state.copyWith(collapsedColumns: cols);
    _persist();
  }

  /// [cells] 다음 칸 수 단계(1 → 3 → 7 → 1)
  static int _nextLaneStep(int cells) {
    const steps = AppState.laneCellSteps;
    final i = steps.indexOf(cells);
    return steps[(i + 1) % steps.length];
  }

  /// 영역 색 점: 영역 접힘(1칸) → 기본 칸 수 → 7칸 → 접힘 순환(모든 단위)
  void cycleAreaColumnWidth(String areaName) {
    final areaLaneIds = state.lanes
        .where((l) => l.area == areaName)
        .map((l) => l.id)
        .toList();
    final key = 'A:$areaName';
    final cols = {...state.collapsedColumns};
    final cells = {...state.laneCells};
    final allSeven =
        areaLaneIds.isNotEmpty &&
        areaLaneIds.every((id) => state.laneCellsOf(id) == 7);

    if (cols[key] == true) {
      cols.remove(key);
      for (final id in areaLaneIds) {
        cells.remove(id);
      }
    } else if (!allSeven) {
      for (final id in areaLaneIds) {
        cells[id] = 7;
      }
    } else {
      cols[key] = true;
      for (final id in areaLaneIds) {
        cells.remove(id);
      }
    }
    state = state.copyWith(collapsedColumns: cols, laneCells: cells);
    _persist();
  }

  /// 열 하나의 칸 수를 다음 단계로(1 → 3 → 7 → 1, 모든 단위)
  void cycleLaneCells(String laneId) =>
      setLaneCells(laneId, _nextLaneStep(state.laneCellsOf(laneId)));

  /// 열 하나의 칸 수를 한 단계 늘리거나(+1) 줄인다(-1). 끝에서는 그대로.
  void stepLaneCells(String laneId, int delta) {
    const steps = AppState.laneCellSteps;
    final i = steps.indexOf(state.laneCellsOf(laneId)) + delta;
    if (i < 0 || i >= steps.length) return;
    setLaneCells(laneId, steps[i]);
  }

  void setLaneCells(String laneId, int cells) {
    assert(AppState.laneCellSteps.contains(cells), '칸 수는 1·3·7: $cells');
    final next = {...state.laneCells};
    if (cells == state.infiniteLaneCells) {
      next.remove(laneId);
    } else {
      next[laneId] = cells;
    }
    state = state.copyWith(laneCells: next);
    _persist();
  }

  /// 좌측 상단 버튼: 모든 계획 열의 칸 수를 다음 단계로(1 → 3 → 7 → 1, 모든
  /// 단위). 열마다 따로 정한 칸 수와 가로 접힘(영역·가운데 단계·줄)을 모두
  /// 지워 모든 계획 열이 같은 칸 수가 된다(issues_1208b BA-1, 가로 접힘
  /// 초기화 버튼의 역할을 겸한다).
  void cycleAllLaneCells() {
    state = state.copyWith(
      infiniteLaneCells: _nextLaneStep(state.infiniteLaneCells),
      laneCells: const {},
      collapsedColumns: const {},
    );
    _persist();
  }

  // ──────────────────── 플래너 입력 · 확인 필요 · 사유 처리 ────────────────────

  void addPlanFromInput({
    required String laneId,
    required String kind,
    required String title,
    required int startDay,
    required int endDay,
    bool connectReviewCycle = false,
    int total = 0,
    String unit = '',
    EpochRange? at,
  }) {
    assert(total >= 0);
    assert(kind != '일정식' || at != null, '일정식은 시작·끝 일시가 있어야 한다');
    assert(at == null || at.endMs > at.startMs, '끝 일시가 시작보다 뒤여야 한다');
    final lane = state.laneById(laneId);
    final finalTitle = title.trim().isNotEmpty
        ? title.trim()
        : '${lane?.shortLabel ?? state.nodeLabel(laneId)} $kind';

    if (kind == '일정식') {
      final block = ScheduleBlock(
        id: newId('sc'),
        startMs: at!.startMs,
        endMs: at.endMs,
        laneId: laneId,
        title: finalTitle,
      );
      state = state.copyWith(
        schedules: [...state.schedules, block],
        selectedDayIndex: state.scheduleDayOf(block),
        clearSelectedBar: true,
      );
    } else {
      final safeEnd = endDay < startDay ? startDay : endDay;
      final bar = at == null
          ? PlanBar(
              id: newId('bar'),
              laneId: laneId,
              title: finalTitle,
              kind: kind,
              startDay: startDay,
              endDay: safeEnd,
              total: total,
              unit: unit.trim(),
              isNew: true,
              connectReviewCycle: connectReviewCycle,
            )
          : PlanBar.timed(
              id: newId('bar'),
              laneId: laneId,
              title: finalTitle,
              kind: kind,
              startMs: at.startMs,
              endMs: at.endMs,
              dayOf: state.dayOf,
              total: total,
              unit: unit.trim(),
              isNew: true,
              connectReviewCycle: connectReviewCycle,
            );
      var updatedReviews = state.reviews;
      if (connectReviewCycle && state.reviewIntervals.isNotEmpty) {
        updatedReviews = [
          ...updatedReviews,
          ReviewEntry(
            id: newId('rv'),
            title: finalTitle,
            laneId: laneId,
            stage: 0,
            dueDay: state.todayIndex + state.reviewIntervals.first,
          ),
        ];
      }
      state = state.copyWith(
        bars: [...state.bars, bar],
        reviews: updatedReviews,
        selectedBarId: bar.id,
        clearSelectedDay: true,
      );
    }
    _persist();
  }

  /// 시간 기록이 다른 시간 기록과 겹치는가(끝과 시작이 맞닿는 것은 허용)
  bool recordOverlaps(EpochRange at, {String? exceptId}) =>
      state.plannerRecords.any(
        (r) =>
            !r.isUntimedDid &&
            r.id != exceptId &&
            at.startMs < r.endMs! &&
            at.endMs > r.startMs!,
      );

  /// 기록 넣기. [at]이 없으면 [day]의 "한 일"(시간 없음). 시간 기록이 다른
  /// 시간 기록과 겹치면 true(저장은 한다).
  bool addPlannerRecordFromInput({
    required int day,
    required String laneId,
    String? barId,
    required String title,
    EpochRange? at,
    String? amountText,
  }) {
    assert(at == null || at.endMs > at.startMs, '끝 일시가 시작보다 뒤여야 한다');
    final bar = barId != null
        ? state.bars.where((b) => b.id == barId).firstOrNull
        : null;
    final resolvedLane = bar?.laneId ?? laneId;
    final resolvedTitle = title.trim().isNotEmpty
        ? title.trim()
        : (bar?.title ?? '기록');

    final overlap = at != null && recordOverlaps(at);
    final rec = at == null
        ? PlannerRecord.untimed(
            id: newId('rec'),
            untimedDay: day,
            laneId: resolvedLane,
            barId: barId,
            title: resolvedTitle,
            amountText: amountText,
          )
        : PlannerRecord.timed(
            id: newId('rec'),
            startMs: at.startMs,
            endMs: at.endMs,
            laneId: resolvedLane,
            barId: barId,
            title: resolvedTitle,
            amountText: amountText,
            hasOverlapWarning: overlap,
          );

    state = state.copyWith(
      plannerRecords: [...state.plannerRecords, rec],
      selectedDayIndex: state.recordDayOf(rec),
      clearSelectedBar: true,
    );
    _persist();
    return overlap;
  }

  void markCheckDone(String checkId) {
    state = state.copyWith(
      checks: state.checks
          .map((c) => c.id == checkId ? c.copyWith(status: .done) : c)
          .toList(),
    );
    _persist();
  }

  /// 사유 기록 창에서 저장하지 않고 취소했을 때: "사유를 남겨야 함(빨강)" 상태로 전환
  void cancelReasonAndMarkNeedReason(String checkId) {
    state = state.copyWith(
      checks: state.checks
          .map((c) => c.id == checkId ? c.copyWith(status: .needReason) : c)
          .toList(),
    );
    _persist();
  }

  void saveReasonAndConfirmNotDone({
    String? checkId,
    required int startDay,
    required int endDay,
    required String reasonText,
  }) {
    final s = startDay <= endDay ? startDay : endDay;
    final e = startDay <= endDay ? endDay : startDay;
    final reason = ReasonPeriod(
      id: newId('rs'),
      startDay: s,
      endDay: e,
      text: reasonText.trim().isEmpty ? '사유 (내용 없이 저장)' : reasonText.trim(),
    );
    final updatedChecks = checkId == null
        ? state.checks
        : state.checks
              .map((c) => c.id == checkId ? c.copyWith(status: .notDone) : c)
              .toList();

    state = state.copyWith(
      reasons: [...state.reasons, reason],
      checks: updatedChecks,
      selectedDayIndex: s,
      clearSelectedBar: true,
    );
    _persist();
  }

  /// 기간 템플릿 추가. [days]는 월~일 7칸(예: '수업 9–13', 없으면 빈칸).
  void addPeriodTemplate({
    required String name,
    required int startDay,
    required int endDay,
    required List<String> days,
    required String note,
  }) {
    assert(days.length == 7);
    final tpl = PeriodTemplate(
      id: newId('tpl'),
      name: name.trim().isEmpty ? '새 템플릿' : name.trim(),
      startDay: startDay,
      endDay: endDay < startDay ? startDay : endDay,
      note: note.trim(),
      colorHex: PeriodTemplate.defaultColorHex,
      days: [for (final d in days) d.trim()],
    );
    state = state.copyWith(templates: [...state.templates, tpl]);
    _persist();
  }

  /// 기간 템플릿 [id]를 고친다(이름, 기간, 한 주, 메모). 색과 경고는 그대로.
  ///
  /// 고친 것은 미래에만 적용된다(뼈대 설계 '기간 템플릿 관리'). 이미 시작한
  /// 템플릿의 한 주 틀이나 시작일을 바꾸면 지난 기간(어제까지)은 옛 틀 그대로
  /// 남기고, 오늘부터를 새 템플릿으로 나눈다. 틀과 시작일이 그대로면 나누지
  /// 않고 이름·메모·끝날만 고친다(끝날은 어제보다 앞으로 당겨지지 않는다).
  void updatePeriodTemplate(
    String id, {
    required String name,
    required int startDay,
    required int endDay,
    required List<String> days,
    required String note,
  }) {
    assert(days.length == 7);
    final old = state.templates.where((t) => t.id == id).firstOrNull;
    assert(old != null, '없는 템플릿: $id');
    if (old == null) return;
    final today = state.todayIndex;
    final newName = name.trim().isEmpty ? old.name : name.trim();
    final newDays = [for (final d in days) d.trim()];
    final started = old.startDay < today;
    final sameFrame =
        startDay == old.startDay &&
        Iterable<int>.generate(7).every((k) => newDays[k] == old.days[k]);

    PeriodTemplate make({
      required String id,
      required String name,
      required int s,
      required int e,
      required List<String> days,
      required String note,
    }) => PeriodTemplate(
      id: id,
      name: name,
      startDay: s,
      endDay: e < s ? s : e,
      note: note,
      colorHex: old.colorHex,
      days: days,
      warning: old.warning,
    );

    final List<PeriodTemplate> pieces;
    if (!started) {
      // 아직 시작 전: 통째로 고친다
      pieces = [
        make(
          id: id,
          name: newName,
          s: startDay,
          e: endDay,
          days: newDays,
          note: note.trim(),
        ),
      ];
    } else if (sameFrame) {
      // 틀이 그대로: 지난 날을 자르지 않는 선에서 끝날만 옮긴다
      final keepUntil = old.endDay < today - 1 ? old.endDay : today - 1;
      pieces = [
        make(
          id: id,
          name: newName,
          s: old.startDay,
          e: endDay < keepUntil ? keepUntil : endDay,
          days: old.days,
          note: note.trim(),
        ),
      ];
    } else {
      // 틀이나 시작일이 바뀜: 어제까지는 옛 것 그대로, 오늘부터 새 것
      final pastEnd = old.endDay < today - 1 ? old.endDay : today - 1;
      final from = startDay > today ? startDay : today;
      pieces = [
        make(
          id: id,
          name: old.name,
          s: old.startDay,
          e: pastEnd,
          days: old.days,
          note: old.note,
        ),
        if (endDay >= from)
          make(
            id: newId('tpl'),
            name: newName,
            s: from,
            e: endDay,
            days: newDays,
            note: note.trim(),
          ),
      ];
    }
    state = state.copyWith(
      templates: [
        for (final t in state.templates)
          if (t.id != id) t else ...pieces,
      ],
    );
    _persist();
  }

  /// 기간 템플릿 [id]를 [endDay]에 끝낸다. 끝날만 당기고 목록에는 남는다.
  /// 시작 전이거나 이미 그 전에 끝난 템플릿은 바뀌지 않는다.
  void endPeriodTemplate(String id, int endDay) {
    state = state.copyWith(
      templates: [
        for (final t in state.templates)
          if (t.id != id || endDay >= t.endDay || endDay < t.startDay)
            t
          else
            PeriodTemplate(
              id: t.id,
              name: t.name,
              startDay: t.startDay,
              endDay: endDay,
              note: t.note,
              colorHex: t.colorHex,
              days: t.days,
              warning: t.warning,
            ),
      ],
    );
    _persist();
  }

  void carryOverPlanBar({required String barId, required int shiftDays}) {
    state = state.copyWith(
      bars: state.bars
          .map((b) => b.id == barId ? b.shifted(shiftDays, state.dayOf) : b)
          .toList(),
    );
    _persist();
  }

  // ──────────────────── 리마인더 동작 ────────────────────

  /// 오늘 했음 표시. 수량 루틴을 수량 없이 체크하면 오늘 수량을 목표로 채운다.
  /// [day]가 있으면 그날(홈 화면 위젯에서 누른 날).
  void toggleRoutine(String routineId, bool done, {int? day}) {
    final today = day ?? state.todayIndex;
    state = state.copyWith(
      routines: [
        for (final r in state.routines)
          if (r.id != routineId)
            r
          else if (r.hasQty && done && r.qtyOn(today) == 0)
            r.withQty(today, r.qtyGoal!)
          else
            r.withDone(today, done),
      ],
    );
    _persist();
  }

  /// 오늘 수량. 목표에 닿으면 오늘 했음.
  void updateRoutineQuantity(String routineId, int qtyVal) {
    state = state.copyWith(
      routines: [
        for (final r in state.routines)
          r.id == routineId
              ? r.withQty(
                  state.todayIndex,
                  math.max(AppState.routineQtyMin, qtyVal),
                )
              : r,
      ],
    );
    _persist();
  }

  String completeReview(String reviewId) {
    final v = state.reviews.where((x) => x.id == reviewId).firstOrNull;
    if (v == null) return '';
    final intervals = v.customIntervals ?? state.reviewIntervals;
    final nextStage = v.stage + 1;

    if (nextStage >= intervals.length) {
      state = state.copyWith(
        reviews: state.reviews
            .map(
              (x) => x.id == reviewId
                  ? x.copyWith(
                      status: .succeeded,
                      clearDueDay: true,
                      postponements: 0,
                    )
                  : x,
            )
            .toList(),
      );
      _persist();
      return '복습을 끝까지 마쳤어요. 성공으로 남겼어요.';
    } else {
      final gap = intervals[nextStage];
      state = state.copyWith(
        reviews: state.reviews
            .map(
              (x) => x.id == reviewId
                  ? x.copyWith(
                      stage: nextStage,
                      dueDay: state.todayIndex + gap,
                      postponements: 0,
                    )
                  : x,
            )
            .toList(),
      );
      _persist();
      return '다음 복습은 $gap일 뒤예요.';
    }
  }

  String postponeReview(String reviewId) {
    final v = state.reviews.where((x) => x.id == reviewId).firstOrNull;
    if (v == null) return '';
    // 놓친 것도 미룬 것과 똑같이 센다: 놓친 복습을 미루는 것은 그 놓침과
    // 같은 한 번이라 저장된 횟수에 1만 더한다(놓침 1 + 미루기 1이 아님).
    final step = _postponeStep(v.postponements);
    state = state.copyWith(
      reviews: [
        for (final x in state.reviews)
          x.id == reviewId
              ? x.copyWith(
                  status: step.expired ? .expired : null,
                  dueDay: step.dueDay,
                  clearDueDay: step.expired,
                  postponements: step.postponements,
                )
              : x,
      ],
    );
    _persist();
    return _postponeMessage(step);
  }

  PostponeStep _postponeStep(int postponements) => postponeStep(
    postponements: postponements,
    today: state.todayIndex,
    max: state.maxPostponements,
    delay: state.missDelayDays,
  );

  String _postponeMessage(PostponeStep step) => postponeMessage(
    step,
    max: state.maxPostponements,
    delay: state.missDelayDays,
  );

  /// 일일·주간 복습의 노드 하나 체크(issues_1208b AM2)
  void toggleReviewNode(ReviewKind kind, int day, String nodeId, bool done) {
    final m =
        state.reviewMarkOf(kind, day) ??
        PeriodicReviewMark(kind: kind, day: day);
    _putReviewMark(
      m.copyWith(
        checked: done
            ? {...m.checked, nodeId}
            : ({...m.checked}..remove(nodeId)),
      ),
    );
  }

  /// 일일 복습 미루기(간격 복습과 같은 규칙). 주간 복습은 미룰 수 없다.
  String postponeDailyReview(int day) {
    final m =
        state.reviewMarkOf(.daily, day) ??
        PeriodicReviewMark(kind: .daily, day: day);
    final step = _postponeStep(m.postponements);
    _putReviewMark(m.copyWith(postponed: step));
    return _postponeMessage(step);
  }

  void _putReviewMark(PeriodicReviewMark m) {
    state = state.copyWith(
      reviewMarks: [
        for (final x in state.reviewMarks)
          if (!x.isFor(m.kind, m.day)) x,
        m,
      ],
    );
    _persist();
  }

  void toggleTodo(String todoId, bool done) {
    state = state.copyWith(
      todos: state.todos
          .map((t) => t.id == todoId ? t.copyWith(done: done) : t)
          .toList(),
    );
    _persist();
  }

  /// 투두 [todoId]의 기한 계획을 정함(없으면 만들고 있으면 고침). 명칭은
  /// 투두 이름도 바꾼다. [laneId]는 줄이 있는 노드여야 한다.
  /// [at]이 있으면 시각 있는 계획(시작·끝 일시), 없으면 [startDay]~[endDay]
  /// 종일 계획.
  void setTodoPlan(
    String todoId, {
    required String title,
    int? startDay,
    int? endDay,
    EpochRange? at,
    required String laneId,
  }) {
    final name = title.trim();
    assert(name.isNotEmpty, '명칭이 비어 있음');
    assert(
      at != null || (startDay != null && endDay != null && startDay <= endDay),
      '기간이 없거나 거꾸로',
    );
    assert(state.laneById(laneId) != null, '줄이 없는 노드: $laneId');
    final todo = state.todos.where((t) => t.id == todoId).firstOrNull;
    if (todo == null) return;
    final old = state.todoPlanOf(todoId);
    final plan = at != null
        ? PlanBar.timed(
            id: old?.id ?? newId('bar'),
            laneId: laneId,
            title: name,
            kind: '투두',
            startMs: at.startMs,
            endMs: at.endMs,
            dayOf: state.dayOf,
            total: 1,
            unit: '건',
            todoId: todoId,
          )
        : PlanBar(
            id: old?.id ?? newId('bar'),
            laneId: laneId,
            title: name,
            kind: '투두',
            startDay: startDay!,
            endDay: endDay!,
            total: 1,
            unit: '건',
            todoId: todoId,
          );
    state = state.copyWith(
      todos: [
        for (final t in state.todos)
          t.id == todoId ? t.copyWith(title: name) : t,
      ],
      bars: [
        for (final b in state.bars)
          if (b.id != plan.id) b,
        plan,
      ],
    );
    _persist();
  }

  /// 투두 [todoId]의 기한 계획을 지움(다시 리마인더에만)
  void clearTodoPlan(String todoId) {
    state = state.copyWith(
      bars: [
        for (final b in state.bars)
          if (b.todoId != todoId) b,
      ],
    );
    _persist();
  }

  /// 루틴 만들기. 수량 목표가 없으면 단위도 저장하지 않는다.
  void addRoutineEntry({
    required String title,
    required Set<int> weekdays,
    int? qtyGoal,
    String? qtyUnit,
    String? nodeId,
  }) {
    assert(weekdays.isNotEmpty, '하는 요일이 하나는 있어야 한다');
    final hasQty = qtyGoal != null && qtyGoal > 0;
    final unit = qtyUnit?.trim() ?? '';
    final item = RoutineEntry(
      id: newId('rt'),
      title: title.trim(),
      weekdays: weekdays,
      startDay: state.todayIndex,
      qtyGoal: hasQty ? qtyGoal : null,
      qtyUnit: !hasQty ? null : (unit.isEmpty ? '개' : unit),
      nodeId: nodeId,
    );
    state = state.copyWith(routines: [...state.routines, item]);
    _persist();
  }

  /// 복습 등록. 간격은 항목에 따로 두지 않고 설정의 복습 간격을 그대로
  /// 쓴다(issues_1208 U-5). [laneId]는 연결할 노드(아무 깊이).
  void addReviewEntry({required String title, String? laneId}) {
    final iv = state.reviewIntervals;
    final item = ReviewEntry(
      id: newId('rv'),
      title: title.trim(),
      laneId: laneId,
      stage: 0,
      // 간격이 하나도 없으면 다음 날짜 없이 등록(알림 작동 안 함).
      dueDay: iv.isEmpty ? null : state.todayIndex + iv.first,
    );
    state = state.copyWith(reviews: [...state.reviews, item]);
    _persist();
  }

  /// 투두 추가. [deadlineMs]가 있으면 지금부터 그 일시까지의 기한 계획
  /// (플래너 투두)을 [nodeId] 줄에 같이 만든다(issues_1208 U-1). 기한이 있으면
  /// 노드는 줄이 있는 노드여야 하고, 기한은 지금보다 뒤여야 한다.
  String addTodoEntry(String title, {String? nodeId, int? deadlineMs}) {
    final item = TodoEntry(
      id: newId('td'),
      title: title.trim(),
      nodeId: nodeId,
    );
    state = state.copyWith(todos: [...state.todos, item]);
    if (deadlineMs != null) {
      assert(nodeId != null && state.laneById(nodeId) != null, '줄 없는 노드');
      setTodoPlan(
        item.id,
        title: item.title,
        laneId: nodeId!,
        at: (startMs: AppClock.nowMs(), endMs: deadlineMs),
      );
    }
    _persist();
    return item.id;
  }

  void updateReminderSettings({
    List<int>? intervals,
    int? maxPostponements,
    int? missDelayDays,
    int? weeklyReviewWeekday,
    int? intervalReviewMinute,
    int? dailyReviewMinute,
    int? weeklyReviewMinute,
  }) {
    state = state.copyWith(
      weeklyReviewWeekday: weeklyReviewWeekday,
      intervalReviewMinute: intervalReviewMinute,
      dailyReviewMinute: dailyReviewMinute,
      weeklyReviewMinute: weeklyReviewMinute,
      reviewIntervals: intervals,
      maxPostponements: maxPostponements?.clamp(
        AppState.maxPostponementsRange.min,
        AppState.maxPostponementsRange.max,
      ),
      missDelayDays: missDelayDays?.clamp(
        AppState.missDelayDaysRange.min,
        AppState.missDelayDaysRange.max,
      ),
    );
    _persist();
  }

  // ──────────────────── 분석 · 회고 동작 ────────────────────

  void addCustomAnalysisView(CustomAnalysisView view) {
    state = state.copyWith(
      customAnalysisViews: [...state.customAnalysisViews, view],
    );
    _persist();
  }

  LeaveBlock? startRetroDraft(RetroDocument draft) {
    final block = state.mainNavBlock(.analysis);
    if (block != null) return block;
    state = state.copyWith(
      mainTab: .analysis,
      analysisSubTab: .retro,
      editingRetroDraft: draft,
    );
    return null;
  }

  void updateRetroDraft(RetroDocument draft) {
    state = state.copyWith(editingRetroDraft: draft);
  }

  void closeRetroDraftWithoutSaving() {
    state = state.copyWith(clearEditingRetro: true);
  }

  void saveCurrentRetroDraft() {
    final draft = state.editingRetroDraft;
    if (draft == null) return;
    final exists = state.retros.any((r) => r.id == draft.id);
    final updated = exists
        ? state.retros.map((r) => r.id == draft.id ? draft : r).toList()
        : [...state.retros, draft];
    state = state.copyWith(
      retros: updated,
      clearEditingRetro: true,
      analysisSubTab: .retro,
    );
    _persist();
  }
}
