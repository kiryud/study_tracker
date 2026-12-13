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
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';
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
  testWidgets('위 캡슐은 포모도로 | 스톱워치 | 시험 | 기록', (t) async {
    final (_, st) = await _launch(t);
    for (final sub in TrackerSubTab.values) {
      expect(_topCell(sub.label), findsOneWidget, reason: sub.label);
    }
    await t.tap(_topCell('스톱워치'));
    await _settle(t);
    expect(st().trackerSubTab, TrackerSubTab.stopwatch);
    expect(find.text('구간 기록'), findsOneWidget);
    expect(find.byTooltip('카운트다운'), findsNothing, reason: '보기 캡슐은 포모도로 칸에만');
    await _teardown(t);
  });

  testWidgets('포모도로 칸: 측정 중 원판 ↔ 카운트다운, 측정은 그대로', (t) async {
    final (n, st) = await _launch(t);
    n.startOrTogglePauseTimer();
    await _settle(t);
    final run = st().activeRun!;
    expect(run.kind, TimerKind.pomo);
    expect(find.byType(PomodoroDiscWidget), findsOneWidget);

    await t.ensureVisible(find.byTooltip('카운트다운'));
    await t.tap(find.byTooltip('카운트다운'));
    await _settle(t);
    expect(st().pomoView, PomoView.countdown);
    expect(st().activeRun!.startMs, run.startMs, reason: '같은 측정');
    expect(find.byType(PomodoroDiscWidget), findsNothing);
    expect(find.byType(DigitalClockDisplay), findsOneWidget);
    // 휴식 불은 두 보기 공통이라 카운트다운에서도 보인다
    expect(find.byKey(const ValueKey('pomo_break_toggle')), findsOneWidget);

    await t.tap(find.byTooltip('포모도로').last);
    await _settle(t);
    expect(st().pomoView, PomoView.dial);
    expect(st().activeRun!.startMs, run.startMs);
    await _teardown(t);
  });
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
