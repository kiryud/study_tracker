// 기능: 측정: 저장 → 다시 열기 복원
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:689
// 옮기기 전: test/measurement_rules_test.dart
//
// 옮기기 전 머리말:
// 측정은 한 번에 하나 · 복원 · 백그라운드(2026-12-07 지시)
// - 세 칸 각각 측정 중: 나머지 두 칸으로 못 감, 기록은 열리고 돌아오면 측정 칸
// - 측정 중 다른 측정 시작(시험·대시보드 습관·다른 타이머) 막힘, 원래 측정 그대로
// - 저장 → 다시 열기: 측정과 측정 칸 복원(시험은 단계·랩까지)
// - 백그라운드: 쉬는 동안의 시간이 그대로 반영, 시험은 경계 시각으로 따라잡음
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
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

void main() {
  const measureTabs = [
    TrackerSubTab.pomo,
    TrackerSubTab.stopwatch,
    TrackerSubTab.exam,
  ];

  group('저장 → 다시 열기: 측정과 측정 칸 복원', () {
    AppState reopen(AppState saved) => AppState.initial().mergePersisted(
      jsonDecode(jsonEncode(saved.toPersistJson())) as Map<String, dynamic>,
    );

    for (final sub in measureTabs) {
      testWidgets(sub.label, (t) async {
        final (n, st) = await _launch(t, sub: sub);
        await _startOn(t, sub);
        if (sub == TrackerSubTab.exam) {
          n.recordExamLap();
          n.advanceExamStep(skipCurrentTest: false);
        } else if (sub == TrackerSubTab.stopwatch) {
          n.recordStopwatchLap();
        }
        // 다른 칸(기록)을 보다가 앱이 꺼짐
        n.setTrackerSubTab(.log);
        final saved = st();

        final back = reopen(saved);
        expect(back.measuringTab, sub);
        expect(back.trackerSubTab, sub);
        expect(back.activeRun?.toJson(), saved.activeRun?.toJson());
        expect(back.activeExamRun?.toJson(), saved.activeExamRun?.toJson());
        await _teardown(t);
      });
    }

    test('측정이 없는 저장본을 합치면 남아 있던 측정이 지워짐', () {
      final withRun = AppState.initial().copyWith(
        activeRun: const ActiveTimerRun(startMs: 1),
      );
      final merged = withRun.mergePersisted(AppState.initial().toPersistJson());
      expect(merged.activeRun, isNull);
      expect(merged.activeExamRun, isNull);
    });
  });
}
