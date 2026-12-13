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
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import '../../flutter_test_config.dart';

const _blockedText = '측정 중에는 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.';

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

Finder _capsuleCell(String label) => find.descendant(
  of: find.byType(NavCapsuleBar).first,
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byType(NavTabCell),
  ),
);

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

  group('측정 중에는 그 칸에만 머묾', () {
    for (final sub in measureTabs) {
      testWidgets('${sub.label} 측정 중: 다른 두 칸 막힘, 기록은 열리고 돌아오면 측정 칸', (t) async {
        final (n, st) = await _launch(t, sub: sub);
        await _startOn(t, sub);
        expect(st().measuringTab, sub);

        for (final other in measureTabs.where((x) => x != sub)) {
          // 캡슐
          await t.tap(_capsuleCell(other.label));
          await _settle(t);
          expect(st().trackerSubTab, sub, reason: '캡슐 → ${other.label}');
          expect(find.text(_blockedText), findsWidgets);
          // 상태 함수·다른 페이지에서 오는 길
          expect(n.setTrackerSubTab(other), TrackerBlock.measuring);
          n.navigateTo(mainTab: .dash);
          n.navigateTo(mainTab: .tracker, trackerSub: other);
          expect(
            st().trackerSubTab,
            sub,
            reason: 'navigateTo → ${other.label}',
          );
        }

        // 기록은 열리고, 뒤로 가면 측정 칸
        await t.tap(_capsuleCell(TrackerSubTab.log.label));
        await _settle(t);
        expect(st().trackerSubTab, TrackerSubTab.log);
        await t.tap(find.byTooltip('뒤로'));
        await _settle(t);
        expect(st().trackerSubTab, sub);
        await _teardown(t);
      });
    }

    testWidgets('측정이 없으면 기록에서 돌아갈 때 마지막으로 보던 칸', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.stopwatch);
      n.setTrackerSubTab(.log);
      n.leaveTrackerLog();
      expect(st().trackerSubTab, TrackerSubTab.stopwatch);
      await _teardown(t);
    });
  });

  group('측정 중 다른 측정 시작 막힘', () {
    testWidgets('일반 타이머 측정 중: 시험 시작 막힘, 측정 그대로', (t) async {
      final (n, st) = await _launch(t);
      await _startOn(t, TrackerSubTab.pomo);
      final run = st().activeRun!;

      expect(n.startExam(st().selectedExamTemplate!), TrackerBlock.measuring);
      expect(st().activeExamRun, isNull);
      expect(st().activeRun!.startMs, run.startMs);
      expect(st().activeRun!.kind, TimerKind.pomo);
      await _teardown(t);
    });

    testWidgets('결과 창이 떠 있으면 새 측정도 막힘', (t) async {
      final (n, st) = await _launch(t);
      await _startOn(t, TrackerSubTab.pomo);
      n.stopActiveTimer();
      // 결과 창을 처리하기 전까지 멈춘 측정이 남아 있다: 다시 시작되면 안 됨
      final stopped = st().activeRun!.toJson();
      expect(st().startBlock, TrackerBlock.pendingResult);
      expect(n.startOrTogglePauseTimer(), TrackerBlock.pendingResult);
      expect(st().activeRun!.toJson(), stopped);
      expect(st().activeRun!.paused, isTrue);
      await _teardown(t);
    });

    test('일반 타이머와 시험이 동시에 있는 상태는 만들 수 없음(assert)', () {
      final st = AppState.initial();
      expect(
        () => st.copyWith(
          activeRun: const ActiveTimerRun(startMs: 0),
          activeExamRun: const ActiveExamRun(
            template: ExamTemplate(
              id: 't',
              name: '',
              kind: ExamKind.single,
              area: '',
              items: [],
            ),
            stepIndex: 0,
            stepStartMs: 0,
            overallStartMs: 0,
            outcomes: [],
          ),
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
