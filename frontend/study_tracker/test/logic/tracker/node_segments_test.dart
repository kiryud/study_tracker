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
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/tracker_levels.dart';
import '../../flutter_test_config.dart';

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
  tearDown(() => resetTestClock());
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
}
