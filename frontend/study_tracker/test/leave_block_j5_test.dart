// issues_1208 J-5: 시험 중에는 트래커 밖으로 나가지 않는다(하단 내비·전체 메뉴·
// 뒤로가기·딥링크). 포모도로·스톱워치는 나가도 측정이 이어지고, 돌아오면 측정
// 칸이 열린다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/settings/settings_pages.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import 'helpers/app_harness.dart';

Finder _nav(String label) => find.descendant(
  of: find.byType(NavTabBar).last,
  matching: find.text(label),
);

const _blocked = '시험 중에는 트래커 밖으로 나갈 수 없어요. 시험을 멈춘 뒤 이동해 주세요.';

Future<AppHarness> _exam(WidgetTester t) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  h.n.selectMainTab(.tracker);
  h.n.setTrackerSubTab(TrackerSubTab.exam);
  expect(h.n.startExam(h.st.examTemplates.first), isNull);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('시험 중 하단 내비 → 트래커 그대로, 스낵바', (t) async {
    final h = await _exam(t);
    await t.tap(_nav('플래너'));
    await t.pump();
    expect(h.st.mainTab, MainNavTab.tracker);
    expect(find.text(_blocked), findsOneWidget);
    expect(h.st.activeExamRun, isNotNull);
    await AppHarness.settle(t);
    await h.dispose();
  });

  testWidgets('시험 중 notifier로 옮겨도 막힌다(전체 메뉴·딥 이동 공통)', (t) async {
    final h = await _exam(t);
    expect(h.n.selectMainTab(.dash), LeaveBlock.examRunning);
    expect(
      h.n.navigateTo(mainTab: .analysis, analysisSub: .retro),
      LeaveBlock.examRunning,
    );
    expect(h.n.selectMainTab(.tracker), isNull);
    expect(h.st.mainTab, MainNavTab.tracker);
    await h.dispose();
  });

  testWidgets('시험 중 뒤로가기 → 그대로, 스낵바', (t) async {
    final h = await _exam(t);
    final popped = await t.binding.handlePopRoute();
    await t.pump();
    expect(popped, isTrue, reason: 'PopScope가 받아 앱이 닫히지 않음');
    expect(h.st.mainTab, MainNavTab.tracker);
    expect(find.text(_blocked), findsOneWidget);
    await AppHarness.settle(t);
    await h.dispose();
  });

  testWidgets('시험 중 딥링크(설정) → 홈(트래커)으로 돌림', (t) async {
    final h = await _exam(t);
    appRouter.go(AppPage.settings.path);
    await AppHarness.settle(t);
    expect(find.byType(SettingsPage), findsNothing);
    expect(
      appRouter.routerDelegate.currentConfiguration.uri.path,
      AppPage.home.path,
    );
    expect(h.st.mainTab, MainNavTab.tracker);
    await h.dispose();
  });

  testWidgets('포모도로 중 하단 내비 → 옮겨지고, 돌아오면 측정이 이어짐', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(TrackerSubTab.pomo);
    expect(h.n.startOrTogglePauseTimer(), isNull);
    await AppHarness.settle(t);
    final run = h.st.activeRun!;
    // 기록 칸을 보다가 나가도 돌아오면 측정 칸
    h.n.setTrackerSubTab(TrackerSubTab.log);
    await AppHarness.settle(t);

    await t.tap(_nav('플래너'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.planner);
    expect(find.text(_blocked), findsNothing);

    h.jumpWallClock(60000);
    await t.tap(_nav('트래커'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.tracker);
    expect(h.st.trackerSubTab, TrackerSubTab.pomo);
    expect(h.st.activeRun, isNotNull);
    expect(h.st.activeRun!.paused, isFalse);
    expect(h.st.activeRun!.startMs, run.startMs);
    // 설정 페이지도 열린다(막는 것은 시험뿐)
    appRouter.push(AppPage.settings.path);
    await AppHarness.settle(t);
    expect(find.byType(SettingsPage), findsOneWidget);
    appRouter.pop();
    await AppHarness.settle(t);
    await h.dispose();
  });
}
