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

Rect _rect(WidgetTester t, Key key) => t.getRect(find.byKey(key));

void main() {
  group('2026-12-08 트래커', () {
    for (final (size, factor) in const [
      (Size(390, 844), 1.0),
      (Size(780, 360), 1.0),
      (Size(1024, 768), TrackerSkeleton.roomyClockFactor),
      (Size(768, 1024), TrackerSkeleton.roomyClockFactor),
    ]) {
      testWidgets(
        '${size.width.toInt()}x${size.height.toInt()}: 시계는 칸의 $factor',
        (t) async {
          await _launch(t, size: size);
          final cell = _rect(t, TrackerSkeleton.clockCellKey);
          final disc = t.getRect(find.byType(PomodoroDiscWidget));
          // 세로는 좌우 16, 가로는 사방 8 여백 안의 짧은 변
          final pad = size.width > size.height ? 16.0 : 32.0;
          final side = size.width > size.height
              ? (cell.width - pad < cell.height - pad
                    ? cell.width - pad
                    : cell.height - pad)
              : (cell.width - pad < cell.height
                    ? cell.width - pad
                    : cell.height);
          expect(disc.width, closeTo(side * factor, 1));
          await _teardown(t);
        },
      );
    }

    testWidgets('목차줄(대상 칸)은 세로·가로 모두 맨 위', (t) async {
      for (final size in const [Size(390, 844), Size(844, 390)]) {
        await _launch(t, size: size);
        final body = t.getRect(find.byType(TrackerSkeleton));
        final target = _rect(t, TrackerSkeleton.targetKey);
        final clock = _rect(t, TrackerSkeleton.clockCellKey);
        expect(target.top - body.top, lessThanOrEqualTo(TrackerSkeleton.pad));
        if (size.width < size.height) {
          expect(target.bottom, lessThanOrEqualTo(clock.top));
        }
        await _teardown(t);
      }
    });
  });
}
