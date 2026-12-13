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
  group('시험 칸', () {
    testWidgets('취소: 확인 창에서 버리면 기록·결과 창 없이 끝', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.exam);
      final logsBefore = st().trackerLogs.length;
      // 시작 버튼은 바로 시작하지 않고 시험 고르기 창을 연다
      await t.tap(find.byTooltip('시험 고르기'));
      await _settle(t);
      expect(st().activeExamRun, isNull);
      final first = st().examTemplates.first;
      await t.tap(find.byKey(ValueKey('exam_tpl_${first.id}')));
      await _settle(t);
      expect(st().activeExamRun?.templateId, first.id);
      await t.tap(find.byTooltip('취소'));
      await _settle(t);
      expect(find.text('측정을 버릴까요?'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('discard_confirm')));
      await _settle(t);
      expect(st().activeExamRun, isNull);
      expect(st().pendingStopResult, isNull);
      expect(st().trackerLogs.length, logsBefore);
      await _teardown(t);
    });

    testWidgets('시험 중에도 앱 바는 트래커, 뒤로가기 없음', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.exam);
      n.startExam(st().selectedExamTemplate!);
      await _settle(t);
      expect(find.text('트래커'), findsWidgets);
      expect(find.text('시험 타이머'), findsNothing);
      expect(find.byTooltip('뒤로'), findsNothing);
      await _teardown(t);
    });

    testWidgets('템플릿 고르기: 종합과 과목별 사이에 구분선과 제목, 고르면 시작', (t) async {
      final (_, st) = await _launch(t, sub: TrackerSubTab.exam);
      await t.tap(find.text('시험 고르기').first);
      await _settle(t);
      final combined = t.getRect(find.text('종합'));
      final divider = t.getRect(find.byKey(const ValueKey('exam_tpl_divider')));
      final single = t.getRect(find.text('과목별'));
      expect(combined.top, lessThan(divider.top));
      expect(divider.bottom, lessThanOrEqualTo(single.top));
      // 과목별 템플릿을 고르면 그 시험이 시작되고 대상 칸이 바뀜
      final pick = st().examTemplates.firstWhere(
        (x) => x.kind == ExamKind.single,
      );
      await t.tap(find.byKey(ValueKey('exam_tpl_${pick.id}')));
      await _settle(t);
      expect(st().activeExamRun?.templateId, pick.id);
      expect(find.text(pick.name), findsWidgets);
      // 단일 시험: 타임라인·전체 진행 막대 없음
      expect(find.byKey(const ValueKey('exam_timeline')), findsNothing);
      expect(find.byKey(const ValueKey('exam_overall_progress')), findsNothing);
      await _teardown(t);
    });
  });
}
