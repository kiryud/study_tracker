// 기능: 시험 중: 트래커 밖으로 나가지 않음
// 근거: 근거 못 찾음
// 옮기기 전: test/leave_block_j5_test.dart
//
// 옮기기 전 머리말:
// issues_1208 J-5: 시험 중에는 내비게이션(하단 내비·레일·서랍·전체 메뉴)과
// 뒤로가기로 트래커 밖에 나가지 않는다. 앱 바·화면 안 바로가기는 열려 있다. 포모도로·스톱워치는 나가도 측정이 이어지고, 돌아오면 측정
// 칸이 열린다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/settings/settings_pages.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import '../../helpers/app_harness.dart';

Finder _nav(String label) => find.descendant(
  of: find.byType(NavTabBar).last,
  matching: find.text(label),
);

const _blocked = '시험 중에는 다른 화면으로 갈 수 없어요.';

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

  testWidgets('시험 중에도 열리는 것: 알림·프로필·타이머 설정 페이지, 기록의 플래너 바로가기', (t) async {
    final h = await _exam(t);
    for (final tip in ['알림', '프로필', '타이머 설정']) {
      await t.tap(find.byTooltip(tip).first);
      await AppHarness.settle(t);
      expect(find.text(_blocked), findsNothing, reason: tip);
      expect(appRouter.canPop(), isTrue, reason: '$tip 페이지가 열림');
      appRouter.pop();
      await AppHarness.settle(t);
    }
    expect(
      h.n.navigateTo(
        mainTab: .planner,
        plannerSub: .planner,
        viaShortcut: true,
      ),
      isNull,
    );
    expect(h.st.mainTab, MainNavTab.planner);
    expect(h.st.activeExamRun, isNotNull, reason: '시험은 이어짐');
    // 돌아오면 시험 칸
    expect(h.n.selectMainTab(.tracker), isNull);
    expect(h.st.trackerSubTab, TrackerSubTab.exam);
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
