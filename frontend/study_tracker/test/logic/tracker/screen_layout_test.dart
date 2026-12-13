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
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_skeleton.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

extension on AppStateNotifier {}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  FakeViewPadding padding = FakeViewPadding.zero,
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = padding;
  t.view.viewPadding = padding;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  n.setPomoView(.dial);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  group('2026-12-08 트래커', () {
    testWidgets('포모도로 휴식 토글: 켬·끔, 측정 중에는 안 바뀜', (t) async {
      final (n, st) = await _launch(t);
      expect(st().pomoBreak, isTrue);
      // 글자 없이 불 하나: 보기 캡슐이 본문 가운데, 불은 그 바로 왼쪽
      final toggle = find.byKey(const ValueKey('pomo_break_toggle'));
      final capsule = t.getRect(
        find.descendant(
          of: find.byKey(TrackerSkeleton.belowKey),
          matching: find.byType(NavCapsuleBar),
        ),
      );
      final below = t.getRect(find.byKey(TrackerSkeleton.belowKey));
      expect(find.text('휴식'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(
        capsule.center.dx,
        moreOrLessEquals(below.center.dx, epsilon: 0.5),
      );
      expect(t.getRect(toggle).right, lessThan(capsule.left));
      expect(t.getRect(toggle).center.dy, moreOrLessEquals(capsule.center.dy));
      await t.tap(find.byKey(const ValueKey('pomo_break_toggle')));
      await _settle(t);
      expect(st().pomoBreak, isFalse);
      n.startOrTogglePauseTimer();
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('pomo_break_toggle')));
      await _settle(t);
      expect(st().pomoBreak, isFalse);
      await _teardown(t);
    });

    testWidgets('복합 시험: 타임라인(지금 단계 강조)·전체 진행, 막대 = 숫자 폭, 원으로 넘김', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.exam);
      final tpl = st().examTemplates.firstWhere(
        (x) => x.kind == ExamKind.combined,
      );
      n.startExam(tpl);
      await _settle(t);
      expect(find.byKey(const ValueKey('exam_timeline')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('exam_overall_progress')),
        findsOneWidget,
      );
      for (final (i, item) in tpl.items.indexed) {
        final label = item.isTest
            ? item.subjectName!
            : (item.breakLabel ?? '쉬는 시간');
        expect(
          find.descendant(
            of: find.byKey(ValueKey('exam_timeline_$i')),
            matching: find.text(label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      final digits = t.getRect(find.byType(DigitalClockDisplay));
      final bar = t.getRect(find.byKey(const ValueKey('exam_progress')));
      expect(bar.width, closeTo(digits.width, 0.5));
      // 다음 단계로 넘어가면 강조가 따라감
      n.advanceExamStep(skipCurrentTest: false);
      await _settle(t);
      expect(st().activeExamRun!.stepIndex, 1);
      n.setExamView(ExamView.ring);
      await _settle(t);
      expect(find.byKey(const ValueKey('exam_ring')), findsOneWidget);
      expect(t.takeException(), isNull);
      await _teardown(t);
    });
  });
}
