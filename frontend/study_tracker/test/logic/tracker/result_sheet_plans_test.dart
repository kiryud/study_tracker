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

  group('화면', () {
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
}
