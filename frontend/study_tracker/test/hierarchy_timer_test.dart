// 다계층 타이머 (2026-12-07 지시): 한 번에 노드 하나만 잰다. 중간 노드도 잴 수
// 있고, 상위 노드 시간은 따로 재지 않고 그 노드와 자손 구간의 합이다.
// 재는 노드가 바뀌거나 일시정지하면 구간을 닫고 새로 연다.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'helpers/test_data.dart';
import 'package:study_tracker/models/tracker_levels.dart';
import 'package:study_tracker/ui/widget/common/node_picker_sheet.dart';
import 'flutter_test_config.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

extension on AppStateNotifier {
  /// 실제 시계를 [m]분 뒤로 옮기고 앱 시계를 맞춘다(앱은 실제 시계만 읽음)
  void advance(int m) {
    final next = AppClock.nowMs() + m * 60000;
    AppClock.nowMs = () => next;
    refreshClock();
  }
}

/// 폰 폭으로 트래커(포모도로 칸)를 띄운다. 예시 대상은 수능 › 28학년도 수능 › 수학 › 개념 학습.
Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(.pomo);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

List<TrackerLogEntry> _session(AppState s, String sid) =>
    s.trackerLogs.where((r) => r.sessionId == sid).toList()
      ..sort((a, b) => a.startMs.compareTo(b.startMs));

void main() {
  tearDown(() => AppClock.nowMs = () => fixedTestNowMs);
  group('측정·구간', () {
    testWidgets('중간 노드(수학)를 잼: 기록 구간 하나가 그 노드', (t) async {
      final (n, st) = await _launch(t);
      n.setTrackerTarget(const TrackerTarget(nodeId: 'n_math'));
      n.startOrTogglePauseTimer();
      final sid = st().activeRun!.sessionId;
      n.advance(10);
      n.stopActiveTimer();
      n.finalizeStopResult(
        registerToPlanner: true,
        chosenTarget: st().pendingStopResult!.target,
      );
      final logs = _session(st(), sid);
      expect(logs, hasLength(1));
      expect(logs.single.nodeId, 'n_math');
      expect(logs.single.durationSeconds, 600);
      expect(logs.single.registered, isTrue);
      await _teardown(t);
    });

    testWidgets('노드를 바꾸면 구간이 끊기고 바로 이어짐, 상위 계층 기록은 저장 안 함', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer(); // 개념 학습(math)
      final sid = st().activeRun!.sessionId;
      n.advance(5);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'mathp'));
      n.advance(7);
      n.stopActiveTimer();
      final segs = st().pendingStopResult!.segments;
      expect(segs.map((s) => s.nodeId), ['math', 'mathp']);
      expect(segs[1].startMs, segs[0].endMs, reason: '끊긴 자리에서 바로 이어짐');
      expect(segs.map((s) => s.seconds), [300, 420]);

      n.finalizeStopResult(
        registerToPlanner: false,
        chosenTarget: st().pendingStopResult!.target,
      );
      final logs = _session(st(), sid);
      expect(logs.map((r) => r.nodeId), ['math', 'mathp']);
      expect(logs.map((r) => r.sessionId).toSet(), {sid});
      expect(
        logs.any((r) => r.nodeId == 'n_math' || r.nodeId == 'A:수능'),
        isFalse,
      );
      await _teardown(t);
    });

    testWidgets('이 계층만 멈추면 재는 노드를 부모로 옮겨 계속 잼', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(4);
      n.stopLevel('math');
      expect(st().trackerTarget!.nodeId, 'n_math');
      expect(st().activeRun!.paused, isFalse);
      expect(st().pendingStopResult, isNull, reason: '측정은 계속');
      n.advance(6);
      expect(n.sessionSecondsUnder('n_math'), 600);
      expect(n.sessionSecondsUnder('math'), 240, reason: '멈춘 계층은 더 늘지 않음');
      expect(n.sessionSecondsUnder('A:수능'), 600);
      await _teardown(t);
    });

    testWidgets('위 계층을 멈추면 그 아래까지 빠지고, 루트를 멈추면 측정 끝', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(2);
      n.stopLevel('n28');
      expect(st().trackerTarget!.nodeId, 'A:수능');
      expect(st().pendingStopResult, isNull);
      n.advance(3);
      n.stopLevel('A:수능');
      final res = st().pendingStopResult!;
      expect(res.segments.map((s) => s.nodeId), ['math', 'A:수능']);
      expect(res.totalSeconds, 300);
      await _teardown(t);
    });

    testWidgets('상위 합산 = 자손 구간 합(계층별 시간)', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(5);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'mathp'));
      n.advance(7);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'eng'));
      n.advance(3);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'gym'));
      n.advance(1);
      n.stopActiveTimer();
      final res = st().pendingStopResult!;
      final lv = {
        for (final l in levelTimes(st().tree, res.segments)) l.node.id: l,
      };
      expect(lv['n_math']!.seconds, 12 * 60);
      expect(lv['n28']!.seconds, 15 * 60);
      expect(lv['A:수능']!.seconds, 15 * 60);
      expect(lv['A:운동']!.seconds, 60);
      expect(lv['n_math']!.depth, 2);
      // 루트들의 합 = 전체
      expect(lv['A:수능']!.seconds + lv['A:운동']!.seconds, res.totalSeconds);
      // 트리 순서(깊이 우선)
      expect(
        levelTimes(st().tree, res.segments).map((l) => l.node.id).toList(),
        ['A:수능', 'n28', 'n_math', 'math', 'mathp', 'eng', 'A:운동', 'gym'],
      );
      await _teardown(t);
    });

    testWidgets('일시정지는 구간을 닫고, 다시 시작하면 같은 노드로 새 구간', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(3);
      n.startOrTogglePauseTimer(); // 일시정지
      n.advance(10);
      expect(n.sessionSecondsUnder('math'), 180, reason: '쉬는 동안 안 늘어남');
      n.startOrTogglePauseTimer(); // 다시 시작
      n.advance(2);
      n.stopActiveTimer();
      final res = st().pendingStopResult!;
      expect(res.segments.map((s) => (s.nodeId, s.seconds)), [
        ('math', 180),
        ('math', 120),
      ]);
      expect(res.totalSeconds, 300, reason: '구간 합 = 잰 시간');
      await _teardown(t);
    });

    testWidgets('측정 중 노드를 옮겨도 집중·휴식 시간은 시작할 때 값', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      final f = st().activeRun!.focusMin;
      expect(f, isNotNull);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'gym'));
      expect(st().activeRun!.focusMin, f);
      expect(st().activeRun!.sessionId, startsWith('s_'));
      await _teardown(t);
    });

    testWidgets('결과 창에서 대상을 고르면: 여러 노드를 쟀으면 노드 없던 구간에만', (t) async {
      final (n, st) = await _launch(t);
      n.setTrackerTarget(null);
      n.startOrTogglePauseTimer();
      final sid = st().activeRun!.sessionId;
      n.advance(2);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'math'));
      n.advance(3);
      n.stopActiveTimer();
      n.finalizeStopResult(
        registerToPlanner: true,
        chosenTarget: const TrackerTarget(nodeId: 'eng'),
      );
      // 노드 하나(math)만 있었으므로 한 노드 측정으로 보고 모두 eng
      expect(_session(st(), sid).map((r) => r.nodeId), ['eng', 'eng']);
      await _teardown(t);
    });
  });

  group('화면', () {
    testWidgets('계층별 시간: 루트부터 지금 노드까지 들여쓰기, 계층마다 시간·멈춤 버튼', (t) async {
      final (n, _) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(5);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'mathp'));
      n.advance(2);
      await _settle(t);
      final ids = ['A:수능', 'n28', 'n_math', 'mathp'];
      // 줄 안 이름 글자의 왼쪽(줄 상자는 margin까지 포함해 재면 같음)
      double nameLeft(String id) => t
          .getRect(
            find
                .descendant(
                  of: find.byKey(ValueKey('level_row_$id')),
                  matching: find.byType(Text),
                )
                .first,
          )
          .left;
      final lefts = [for (final id in ids) nameLeft(id)];
      for (var i = 1; i < lefts.length; i++) {
        expect(
          lefts[i] - lefts[i - 1],
          closeTo(18, 0.5),
          reason: '한 계층에 18씩 들여씀',
        );
      }
      String time(String id) =>
          t.widget<Text>(find.byKey(ValueKey('level_time_$id'))).data!;
      expect(time('A:수능'), '07:00');
      expect(time('n_math'), '07:00');
      expect(time('mathp'), '02:00');
      for (final name in ['수능', '28학년도 수능', '수학', '기출 풀이']) {
        expect(find.byTooltip('$name 멈추기'), findsOneWidget);
      }
      await _teardown(t);
    });

    testWidgets('계층별 시간이 생겨도 시계·버튼 위치 그대로(몸통 아래, 스크롤로 봄)', (t) async {
      final (n, _) = await _launch(t);
      n.setTrackerTarget(null);
      await _settle(t);
      final disc = t.getRect(find.byType(PageView));
      final play = t.getRect(find.byTooltip('시작'));
      n.setTrackerTarget(const TrackerTarget(nodeId: 'math'));
      n.startOrTogglePauseTimer();
      await _settle(t);
      expect(find.byKey(const ValueKey('level_times')), findsOneWidget);
      expect(t.getRect(find.byType(PageView)), disc);
      expect(t.getRect(find.byTooltip('일시정지')), play);
      await _teardown(t);
    });

    testWidgets('멈춤 창: 이 계층만 멈추기 / 모두 멈추기 / 취소, 루트는 바로 결과 창', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(3);
      await _settle(t);
      Future<void> tapStop(String name) async {
        await t.ensureVisible(find.byTooltip('$name 멈추기'));
        await t.tap(find.byTooltip('$name 멈추기'));
        await _settle(t);
      }

      await tapStop('수학');
      expect(find.text('어디까지 멈출까요?'), findsOneWidget);
      await t.tap(find.text('취소'));
      await _settle(t);
      expect(st().trackerTarget!.nodeId, 'math');

      await tapStop('수학');
      await t.tap(find.text('이 계층만 멈추기'));
      await _settle(t);
      expect(st().trackerTarget!.nodeId, 'n28');
      expect(st().pendingStopResult, isNull);

      await tapStop('28학년도 수능');
      await t.tap(find.text('모두 멈추기'));
      await _settle(t);
      expect(st().pendingStopResult, isNotNull);
      n.dismissStopResultWithoutSaving();
      await _settle(t);

      n.startOrTogglePauseTimer();
      n.advance(1);
      await _settle(t);
      await tapStop('수능');
      expect(find.text('어디까지 멈출까요?'), findsNothing, reason: '루트는 창 없이');
      expect(st().pendingStopResult, isNotNull);
      await _teardown(t);
    });

    testWidgets('측정 중 대상 칸: 지금 노드 자리에서 열고, 지금 → 앞으로 확인 후 옮김', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(4);
      await _settle(t);
      await t.tap(find.text(st().formatTargetPath(st().trackerTarget)).first);
      await _settle(t);
      expect(find.text('재는 대상 옮기기'), findsOneWidget);
      // 지금 노드(개념 학습)가 고른 자리
      expect(
        t.widget<Text>(find.byKey(const ValueKey('picker_path'))).data,
        '수능 › 28학년도 수능 › 수학 › 개념 학습',
      );
      // 중간 노드(수학)로 올라가 고름
      await t.tap(find.byKey(const ValueKey('picker_trail_n_math')));
      await _settle(t);
      await t.tap(find.text('여기로 넘어가기'));
      await _settle(t);
      expect(find.text('수학로 넘어가기'), findsOneWidget);
      expect(find.text('지금'), findsOneWidget);
      expect(find.text('앞으로'), findsOneWidget);
      expect(find.text('수능 › 28학년도 수능 › 수학'), findsWidgets);
      expect(st().trackerTarget!.nodeId, 'math', reason: '확인 전에는 그대로');
      await t.tap(find.text('넘어가기'));
      await _settle(t);
      expect(st().trackerTarget!.nodeId, 'n_math');
      expect(st().activeRun!.segments.single.nodeId, 'math');
      await _teardown(t);
    });

    testWidgets('고르기 창 계획 연결 단계: 계획 막대만, 하드코딩된 오늘 할 일은 없음', (t) async {
      await _launch(t);
      TrackerTarget? picked;
      showNodePickerSheet(
        t.element(find.byType(Scaffold).first),
        start: 'math',
      ).then((v) => picked = v);
      await _settle(t);
      await t.tap(find.text('이 노드로 재기'));
      await _settle(t);
      expect(find.text('계획 연결 (선택)'), findsOneWidget);
      expect(find.text('오늘 하기로 한 것'), findsNothing);
      await t.tap(find.text('계획 연결 없이 시작'));
      await _settle(t);
      expect(picked?.nodeId, 'math');
      expect(picked?.barId, isNull);
      await _teardown(t);
    });

    testWidgets('고르기 창: 하위 칩(하위 개수)로 내려가 중간 노드 확정', (t) async {
      await _launch(t);
      TrackerTarget? picked;
      showNodePickerSheet(
        t.element(find.byType(Scaffold).first),
        allowPlanLink: false,
      ).then((v) => picked = v);
      await _settle(t);
      expect(find.text('영역을 골라요'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('picker_kid_A:수능')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('picker_kid_n28')));
      await _settle(t);
      // 하위 칩에 하위 개수(28학년도 수능 › 수학 아래 2개)
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('picker_kid_n_math')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const ValueKey('picker_kid_n_math')));
      await _settle(t);
      await t.tap(find.text('이 노드로 재기'));
      await _settle(t);
      expect(picked?.nodeId, 'n_math');
      await _teardown(t);
    });

    testWidgets('결과 창: 계획 없는 대상이면 계획 체크가 안 뜨고, 고를 때 연결한 계획만 기록에', (t) async {
      final (n, st) = await _launch(t);
      // math는 오늘을 포함하는 계획 막대가 있는 줄. 계획 연결 없이 잼
      n.setTrackerTarget(const TrackerTarget(nodeId: 'math'));
      n.startOrTogglePauseTimer();
      var sid = st().activeRun!.sessionId;
      n.advance(5);
      n.stopActiveTimer();
      await _settle(t);
      expect(find.text('무엇을 했나요'), findsNothing);
      expect(find.text('이번 시기에 하기로 한 이것을 했다'), findsNothing);
      expect(find.text('오늘 하기로 한 이것을 했다'), findsNothing);
      await t.tap(find.text('플래너에 등록'));
      await _settle(t);
      expect(_session(st(), sid).single.barId, isNull);
      expect(_session(st(), sid).single.title, '');

      // 고를 때 계획(b2)을 연결했으면 그 계획이 기록에 남고 제목도 그 계획
      n.setTrackerTarget(const TrackerTarget(nodeId: 'math', barId: 'b2'));
      n.startOrTogglePauseTimer();
      sid = st().activeRun!.sessionId;
      n.advance(5);
      n.stopActiveTimer();
      await _settle(t);
      await t.tap(find.text('플래너에 등록'));
      await _settle(t);
      final log = _session(st(), sid).single;
      expect(log.barId, 'b2');
      expect(log.title, st().bars.firstWhere((b) => b.id == 'b2').title);
      await _teardown(t);
    });

    testWidgets('결과 창 계층별 시간, 기록 탭은 세션 머리 줄 아래 구간', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      final sid = st().activeRun!.sessionId;
      n.advance(5);
      n.moveActiveTarget(const TrackerTarget(nodeId: 'mathp'));
      n.advance(7);
      n.stopActiveTimer();
      await _settle(t);
      expect(find.byKey(const ValueKey('result_levels')), findsOneWidget);
      for (final id in ['A:수능', 'n28', 'n_math', 'math', 'mathp']) {
        expect(find.byKey(ValueKey('result_level_$id')), findsOneWidget);
      }
      double nameLeft(String id) => t
          .getRect(
            find
                .descendant(
                  of: find.byKey(ValueKey('result_level_$id')),
                  matching: find.byType(Text),
                )
                .first,
          )
          .left;
      expect(nameLeft('mathp') - nameLeft('A:수능'), closeTo(3 * 14, 0.5));
      await t.tap(find.text('등록 없이 넘기기'));
      await _settle(t);

      n.setTrackerSubTab(.log);
      await _settle(t);
      expect(find.byKey(ValueKey('log_session_$sid')), findsOneWidget);
      expect(find.textContaining('구간 2개'), findsOneWidget);
      await _teardown(t);
    });
  });

  group('v3 → v4 마이그레이션', () {
    Map<String, dynamic> v3({
      Map<String, dynamic>? run,
      Map<String, dynamic>? target,
    }) => {
      'schemaVersion': 3,
      'nodes': [for (final x in TestData.seedNodes()) x.toJson()],
      'trackerTarget': target ?? {'area': '수능', 'mid': '28학년도 수능'},
      'trackerLogs': [
        {
          'id': 'a',
          'startMs': 0,
          'endMs': 60000,
          'laneId': 'math',
          'area': '수능',
          'barId': 'b2',
        },
        {'id': 'b', 'startMs': 100, 'endMs': 200, 'area': '운동'},
        {'id': 'c', 'startMs': 300, 'endMs': 400},
      ],
      'activeRun': ?run,
    };

    test('기록: laneId → 같은 id 노드, area만 → 영역 루트, 세션마다 구간 하나', () {
      final j = migrateAppStateJson(v3());
      expect(j['schemaVersion'], AppState.schemaVersion);
      final logs = [
        for (final e in j['trackerLogs'] as List)
          TrackerLogEntry.fromJson(e as Map<String, dynamic>),
      ];
      expect(logs.map((r) => r.nodeId), ['math', 'A:운동', null]);
      expect(logs.map((r) => r.sessionId), ['a', 'b', 'c']);
      expect(logs.first.barId, 'b2');
      for (final e in j['trackerLogs'] as List) {
        expect((e as Map).containsKey('laneId'), isFalse);
        expect(e.containsKey('area'), isFalse);
      }
    });

    test('대상: area+mid → 영역 아래 그 이름 노드, laneId → 그 노드', () {
      final mid = migrateAppStateJson(v3());
      expect(
        TrackerTarget.fromJson(
          mid['trackerTarget'] as Map<String, dynamic>,
        ).nodeId,
        'n28',
      );
      final lane = migrateAppStateJson(
        v3(target: {'laneId': 'mathp', 'area': '수능', 'barId': 'b9'}),
      );
      final tg = TrackerTarget.fromJson(
        lane['trackerTarget'] as Map<String, dynamic>,
      );
      expect((tg.nodeId, tg.barId), ('mathp', 'b9'));
    });

    test('측정 중이던 것: 하위 대상은 버리고 지금까지를 구간 하나로', () {
      final running = migrateAppStateJson(
        v3(
          target: {'laneId': 'math'},
          run: {
            'startMs': 1000,
            'paused': false,
            'children': [
              {'laneId': 'mathp', 'startMs': 2000, 'pauseAccAtStartMs': 0},
            ],
          },
        ),
      );
      final r = ActiveTimerRun.fromJson(
        running['activeRun'] as Map<String, dynamic>,
      );
      expect((running['activeRun'] as Map).containsKey('children'), isFalse);
      expect(r.openSegStart, 1000);
      expect(r.segments, isEmpty);

      final paused = migrateAppStateJson(
        v3(
          target: {'laneId': 'math'},
          run: {
            'startMs': 1000,
            'paused': true,
            'pausedAtMs': 61000,
            'pauses': 1,
          },
        ),
      );
      final p = ActiveTimerRun.fromJson(
        paused['activeRun'] as Map<String, dynamic>,
      );
      expect(p.segments.single.nodeId, 'math');
      expect(p.segments.single.seconds, 60);
      expect(p.openSegStart, isNull);
    });

    test('다시 돌려도 같고, 불러오면 노드 경로로 보임', () {
      final once = migrateAppStateJson(
        v3(run: {'startMs': 1, 'paused': false}),
      );
      final twice = migrateAppStateJson(
        jsonDecode(jsonEncode(once)) as Map<String, dynamic>,
      );
      expect(jsonEncode(twice), jsonEncode(once));
      final st = AppState.initial().mergePersisted(v3());
      expect(st.formatTargetPath(st.trackerTarget), '수능 › 28학년도 수능');
      expect(st.nodePath('A:운동'), '운동');
    });

    test('트리 계산: 노드 총 시간 = 그 노드와 자손 구간 합', () {
      final tree = NodeTree(TestData.seedNodes());
      const segs = [
        TimerSegment(nodeId: 'math', startMs: 0, endMs: 60000),
        TimerSegment(nodeId: 'n_math', startMs: 60000, endMs: 90000),
        TimerSegment(nodeId: 'gym', startMs: 90000, endMs: 100000),
        TimerSegment(startMs: 100000, endMs: 200000),
      ];
      expect(secondsUnder(tree, segs, 'n_math'), 90);
      expect(secondsUnder(tree, segs, 'math'), 60);
      expect(secondsUnder(tree, segs, 'A:수능'), 90);
      expect(secondsUnder(tree, segs, 'A:운동'), 10);
    });
  });
}
