import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';

import '../../flutter_test_config.dart';

const _minute = 60000;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  addTearDown(() => resetTestClock());
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

/// [sub] 칸에서 측정을 시작한다(화면의 시작 버튼)
/// 시험은 시작 버튼이 시험 고르기 창을 열고, 첫 템플릿을 고르면 시작한다.
Future<void> _startOn(WidgetTester t, TrackerSubTab sub) async {
  if (sub != TrackerSubTab.exam) {
    await t.tap(find.byTooltip('시작'));
    await _settle(t);
    return;
  }
  await t.tap(find.byTooltip('시험 고르기'));
  await _settle(t);
  await t.tap(
    find
        .byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('exam_tpl_') &&
              w.key != const ValueKey('exam_tpl_divider'),
        )
        .first,
  );
  await _settle(t);
}

/// 시계를 [ms]만큼 앞으로(타이머 콜백 없이: 앱이 쉬는 동안)
void _advanceWallClock(int ms) {
  final now = AppClock.nowMs() + ms;
  AppClock.nowMs = () => now;
}

/// 앱이 백그라운드에서 돌아옴
Future<void> _resume(WidgetTester t) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
  await t.pump(); // 틱을 기다리지 않음
}

void main() {
  group('백그라운드: 쉬는 동안의 시간이 반영됨', () {
    testWidgets('스톱워치 30분: 복귀 즉시 1800초', (t) async {
      final (_, st) = await _launch(t, sub: TrackerSubTab.stopwatch);
      await _startOn(t, TrackerSubTab.stopwatch);
      final before = st().activeRun!.elapsedSecondsAt(st().nowEpochMs);
      _advanceWallClock(30 * _minute);
      await _resume(t);
      final after = st().activeRun!.elapsedSecondsAt(st().nowEpochMs);
      expect(after - before, closeTo(1800, 0.001));
      await _teardown(t);
    });

    testWidgets('시험: 경계를 두 번 지나도 각 단계는 경계 시각에 시작', (t) async {
      final (_, st) = await _launch(t, sub: TrackerSubTab.exam);
      await _startOn(t, TrackerSubTab.exam);
      final tpl = st().activeExamTemplate!;
      final start = st().activeExamRun!.stepStartMs;
      final first = tpl.items[0].durationMs;
      final second = tpl.items[1].durationMs;
      // 첫 단계 + 둘째 단계 + 10분이 지난 뒤 돌아옴
      _advanceWallClock(first + second + 10 * _minute);
      await _resume(t);

      final ex = st().activeExamRun!;
      expect(ex.stepIndex, 2);
      expect(ex.stepStartMs, start + first + second);
      expect(ex.outcomes[0].usedSeconds, tpl.items[0].durationMs / 1000);

      // 다시 불러도 그대로(멱등)
      final again = ex.toJson();
      await _resume(t);
      expect(st().activeExamRun!.toJson(), again);
      await _teardown(t);
    });

    testWidgets('시험: 끝날 시각을 지나 돌아오면 결과 창, 끝은 마지막 경계 시각', (t) async {
      final (_, st) = await _launch(t, sub: TrackerSubTab.exam);
      await _startOn(t, TrackerSubTab.exam);
      final tpl = st().activeExamTemplate!;
      final start = st().activeExamRun!.overallStartMs;
      final total = tpl.items.fold<int>(0, (a, i) => a + i.durationMs);
      _advanceWallClock(total + 60 * _minute);
      await _resume(t);

      expect(st().activeExamRun, isNull);
      final res = st().pendingStopResult!;
      expect(res.endMs, start + total);
      expect(
        res.examOutcomes!.every((o) => o.usedSeconds == o.plannedMinutes * 60),
        isTrue,
      );
      await _teardown(t);
    });
  });
}
