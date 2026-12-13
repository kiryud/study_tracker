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
  group('공통 골격: 세 칸의 자리 같음', () {
    const slots = [
      TrackerSkeleton.targetKey,
      TrackerSkeleton.optionsKey,
      TrackerSkeleton.controlsKey,
      TrackerSkeleton.clockCellKey,
    ];
    for (final size in const [Size(780, 360), Size(844, 390), Size(390, 844)]) {
      testWidgets(
        '${size.width.toInt()}x${size.height.toInt()}: 대상·옵션·조작·시계 칸 위치·크기 같음',
        (t) async {
          final (n, st) = await _launch(t, size: size);
          Map<Key, Rect> rects() => {for (final k in slots) k: _rect(t, k)};
          final pomo = rects();
          for (final sub in [TrackerSubTab.stopwatch, TrackerSubTab.exam]) {
            n.setTrackerSubTab(sub);
            await _settle(t);
            expect(rects(), pomo, reason: '$sub');
          }
          // 시험 진행 중에도 같은 자리, 버튼은 화면 안
          n.startExam(st().selectedExamTemplate!);
          await _settle(t);
          expect(rects(), pomo, reason: '시험 진행 중');
          final screen = Offset.zero & size;
          for (final tip in ['취소', '이 과목 끝내기', '정지']) {
            final r = t.getRect(find.byTooltip(tip));
            expect(
              screen.contains(r.topLeft) && screen.contains(r.bottomRight),
              isTrue,
              reason: tip,
            );
          }
          expect(t.takeException(), isNull);
          await _teardown(t);
        },
      );
    }
  });
}
