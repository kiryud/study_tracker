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
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 폰 폭으로 트래커를 띄우고 notifier·state 읽기를 돌려준다.
Future<(AppStateNotifier, AppState Function())> _launch(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 844);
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

/// 위 캡슐(트래커 칸)의 [label] 칸
Finder _topCell(String label) => find.descendant(
  of: find.byType(NavCapsuleBar).first,
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byType(NavTabCell),
  ),
);

void main() {
  testWidgets('측정 중에는 다른 측정 칸(스톱워치·시험)으로 못 감, 기록은 감', (t) async {
    final (n, st) = await _launch(t);
    n.startOrTogglePauseTimer();
    await _settle(t);

    await t.tap(_topCell('스톱워치'));
    await _settle(t);
    expect(st().trackerSubTab, TrackerSubTab.pomo);
    expect(find.text('측정 중에는 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.'), findsOneWidget);
    expect(n.setTrackerSubTab(.stopwatch), TrackerBlock.measuring);
    expect(n.setTrackerSubTab(.exam), TrackerBlock.measuring);

    expect(n.setTrackerSubTab(.log), isNull);
    // 메뉴에서 다른 타이머 칸을 골라도 측정 중인 칸으로
    n.navigateTo(mainTab: .tracker, trackerSub: .stopwatch);
    expect(st().trackerSubTab, TrackerSubTab.pomo);

    n.stopActiveTimer();
    n.dismissStopResultWithoutSaving();
    expect(n.setTrackerSubTab(.stopwatch), isNull);
    await _teardown(t);
  });
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
