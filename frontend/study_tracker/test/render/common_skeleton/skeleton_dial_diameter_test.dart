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
  group('공통 골격: 세 칸의 자리 같음', () {
    for (final size in const [Size(780, 360), Size(844, 390), Size(390, 844)]) {
      final landscape = size.width > size.height;

      if (landscape) {
        testWidgets(
          '${size.width.toInt()}x${size.height.toInt()}: 눈금 바깥 지름 ≥ 본문 높이 - 16',
          (t) async {
            await _launch(t, size: size);
            final body = t.getRect(find.byType(TrackerSkeleton));
            final disc = t.getRect(find.byType(PomodoroDiscWidget));
            final tick = PomodoroDiscWidget.tickDiameter(
              disc.width,
              fitTicks: true,
            );
            expect(tick, greaterThanOrEqualTo(body.height - 16));
            await _teardown(t);
          },
        );
      }
    }
  });
}
