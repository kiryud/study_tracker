import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_skeleton.dart';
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

void main() {
  testWidgets('스톱워치 세로: 숫자 → 버튼 → 구간 기록 → 구간 목록(남는 높이)', (t) async {
    final (n, _) = await _launch(t);
    n.setTrackerTarget(null);
    n.setTrackerSubTab(.stopwatch);
    n.startOrTogglePauseTimer();
    await _settle(t);
    final digits = t.getRect(find.byType(DigitalClockDisplay));
    final list = t.getRect(find.byKey(const ValueKey('sw_lap_list')));
    final lapBtn = t.getRect(find.text('구간 기록'));
    final stop = t.getRect(find.byTooltip('정지'));
    expect(digits.bottom, lessThanOrEqualTo(stop.top));
    expect(
      stop.bottom,
      lessThanOrEqualTo(lapBtn.top),
      reason: '구간 기록은 실행 버튼 아래',
    );
    expect(lapBtn.bottom, lessThanOrEqualTo(list.top));
    // 아래 영역은 남는 높이 전부, 목록은 그중 구간 기록 버튼 아래 전부
    final below = t.getRect(find.byKey(TrackerSkeleton.belowKey));
    expect(below.height, greaterThanOrEqualTo(TrackerSkeleton.minBelowStacked));
    expect(list.bottom, below.bottom);
    expect(list.top, closeTo(lapBtn.bottom, 16));
    // 목록은 하단 내비 바로 위까지
    final nav = t.getRect(find.byType(NavTabBar));
    expect(nav.top - list.bottom, lessThan(1));
    await _teardown(t);
  });
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
