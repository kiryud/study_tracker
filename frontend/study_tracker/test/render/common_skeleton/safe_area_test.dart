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
  group('안전 영역: 아래 인셋 21·왼쪽 인셋 47', () {
    const size = Size(780, 360);
    const pad = FakeViewPadding(bottom: 21, left: 47);

    testWidgets('780x360: 시계 칸 위·아래 여백 같고 본문은 화면 아래 끝까지, 레일은 왼쪽 인셋 밖', (
      t,
    ) async {
      await _launch(t, size: size, padding: pad);
      final body = t.getRect(find.byType(TrackerSkeleton));
      expect(body.bottom, size.height, reason: '본문은 화면 아래 끝까지');
      final disc = t.getRect(find.byType(PomodoroDiscWidget));
      final top = disc.top - body.top;
      final bottom = body.bottom - disc.bottom;
      expect((top - bottom).abs(), lessThanOrEqualTo(1));
      expect(
        t.getRect(find.byKey(const ValueKey('side_nav'))).left,
        greaterThanOrEqualTo(47),
      );
      await _teardown(t);
    });
  });
}
