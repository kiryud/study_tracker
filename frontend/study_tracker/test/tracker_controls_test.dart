// 트래커 조작 버튼·결과 창 중 칸 전환·가로 폰 시트(2026-12-07 지시)
// - 버튼: [취소][시작·일시정지][정지], 취소·정지는 측정 중에만. 취소는 확인 창 뒤 버림.
// - 측정 결과 창이 떠 있으면 트래커 칸을 바꾸지 못함(모든 칸 같은 규칙).
// - 스톱워치 시계와 구간 목록 사이에 계층별 시간 없음, 미니 탭 캡슐에 그림자 없음.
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
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

/// 버튼이 켜져 있는지(꺼지면 흐리게 0.35)
bool _enabled(WidgetTester t, String tooltip) =>
    t
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byTooltip(tooltip),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity ==
    1.0;

Finder _capsuleCell(String label) => find.descendant(
  of: find.byType(NavCapsuleBar).first,
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byType(NavTabCell),
  ),
);

void main() {
  for (final sub in [TrackerSubTab.pomo, TrackerSubTab.stopwatch]) {
    group('${sub.label} 조작 버튼', () {
      testWidgets('순서: 취소 · 시작 · 정지, 측정 전에는 취소·정지 꺼짐', (t) async {
        final (n, _) = await _launch(t, sub: sub);
        final cancel = t.getCenter(find.byTooltip('취소'));
        final play = t.getCenter(find.byTooltip('시작'));
        final stop = t.getCenter(find.byTooltip('정지'));
        expect(cancel.dx, lessThan(play.dx));
        expect(play.dx, lessThan(stop.dx));
        expect(cancel.dy, closeTo(play.dy, 0.5));
        expect(stop.dy, closeTo(play.dy, 0.5));
        expect(_enabled(t, '취소'), isFalse);
        expect(_enabled(t, '정지'), isFalse);

        n.startOrTogglePauseTimer();
        await _settle(t);
        expect(_enabled(t, '취소'), isTrue);
        expect(_enabled(t, '정지'), isTrue);
        n.startOrTogglePauseTimer(); // 일시정지 중에도 켜짐
        await _settle(t);
        expect(_enabled(t, '취소'), isTrue);
        expect(_enabled(t, '정지'), isTrue);
        await _teardown(t);
      });

      testWidgets('취소: 확인 창에서 계속 측정이면 그대로, 버리기면 기록·결과 창 없이 끝', (t) async {
        final (n, st) = await _launch(t, sub: sub);
        final logs = st().trackerLogs.length;
        final target = st().trackerTarget;
        n.startOrTogglePauseTimer();
        await t.pump(const Duration(seconds: 3));
        await _settle(t);

        await t.tap(find.byTooltip('취소'));
        await _settle(t);
        expect(find.text('측정을 버릴까요?'), findsOneWidget);
        await t.tap(find.text('계속 측정'));
        await _settle(t);
        expect(st().activeRun, isNotNull);

        await t.tap(find.byTooltip('취소'));
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('discard_confirm')));
        await _settle(t);
        expect(st().activeRun, isNull);
        expect(st().pendingStopResult, isNull);
        expect(st().trackerLogs.length, logs);
        expect(st().trackerTarget, target, reason: '재는 대상은 그대로');
        expect(_enabled(t, '취소'), isFalse);
        await _teardown(t);
      });

      testWidgets('정지: 결과 창이 뜨고, 떠 있는 동안 다른 칸(시험·기록 포함)으로 못 감', (t) async {
        final (n, st) = await _launch(t, sub: sub);
        n.startOrTogglePauseTimer();
        await t.pump(const Duration(seconds: 3));
        await t.tap(find.byTooltip('정지'));
        await _settle(t);
        expect(st().pendingStopResult, isNotNull);
        for (final other in TrackerSubTab.values.where((x) => x != sub)) {
          await t.tap(_capsuleCell(other.label), warnIfMissed: false);
          await _settle(t);
          expect(st().trackerSubTab, sub, reason: '${other.label}로 바뀌면 안 됨');
          expect(st().trackerNavBlock(other), TrackerBlock.pendingResult);
        }
        expect(find.text('측정 결과를 먼저 저장하거나 버려 주세요.'), findsWidgets);
        n.dismissStopResultWithoutSaving();
        await _settle(t);
        expect(st().trackerNavBlock(TrackerSubTab.log), isNull);
        await _teardown(t);
      });
    });
  }

  testWidgets('스톱워치: 측정 중에도 시계와 구간 목록 사이에 계층별 시간 없음', (t) async {
    final (n, _) = await _launch(t, sub: TrackerSubTab.stopwatch);
    n.setTrackerTarget(const TrackerTarget(nodeId: 'math'));
    n.startOrTogglePauseTimer();
    await _settle(t);
    expect(find.byKey(const ValueKey('level_times')), findsNothing);
    await _teardown(t);
  });

  testWidgets('미니 탭 캡슐에 그림자 없음', (t) async {
    await _launch(t);
    final boxes = t
        .widgetList<Container>(
          find.descendant(
            of: find.byType(NavCapsuleBar).first,
            matching: find.byType(Container),
          ),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>();
    expect(
      boxes.every((d) => d.boxShadow == null || d.boxShadow!.isEmpty),
      isTrue,
    );
    await _teardown(t);
  });

  testWidgets('가로 폰 숫자 표시 시트: 견본 세 개가 가로 한 줄', (t) async {
    final (n, _) = await _launch(t, size: const Size(844, 390));
    n.setPomoView(.countdown);
    await _settle(t);
    await t.tap(find.byTooltip('숫자 표시 바꾸기'));
    await _settle(t);
    final rects = [
      for (final s in NumberSkin.values)
        t.getRect(find.byKey(ValueKey('skin_swatch_${s.key}'))),
    ];
    for (final r in rects) {
      expect(r.center.dy, closeTo(rects.first.center.dy, 1), reason: '같은 줄');
    }
    final xs = [
      for (final s in NumberSkin.values)
        t.getRect(find.byKey(ValueKey('skin_swatch_${s.key}'))).left,
    ];
    expect(xs, orderedEquals([...xs]..sort()));
    await _teardown(t);
  });

  test('원판: 별은 눈금 자리 위, 별 바깥 끝 = 눈금 바깥 끝, 칸 맞춤이면 눈금 지름 = 칸', () {
    expect(
      PomodoroDiscWidget.starRing + PomodoroDiscWidget.starHalf,
      PomodoroDiscWidget.tickOuter,
    );
    expect(
      PomodoroDiscWidget.starRing - PomodoroDiscWidget.starHalf,
      lessThanOrEqualTo(6),
      reason: '별이 눈금 안쪽 끝(r+6)까지 덮음',
    );
    expect(PomodoroDiscWidget.tickDiameter(300, fitTicks: true), 300);
  });
}
