// 타이머 크기 반응형(2026-12-06 지시): 남는 공간을 시계가 채우고, 높이가 낮고
// 폭이 넉넉하면(가로 폰) 시계 왼쪽·조작 오른쪽으로 좌우 배치.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/timer_body_layout.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 포모도로 타이머 화면을 [size]로 띄운다.
Future<void> _launch(WidgetTester t, Size size) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final n = ProviderScope.containerOf(
    t.element(find.byType(StudyTrackerApp)),
  ).read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(.timer);
  n.setTimerMethod(.pomo);
  await _settle(t);
}

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

RenderTimerBodyLayout _body(WidgetTester t) =>
    t.renderObject<RenderTimerBodyLayout>(find.byType(TimerBodyLayout));

double _disc(WidgetTester t) => t.getSize(find.byType(PomodoroDiscWidget)).width;

Offset _play(WidgetTester t) => t.getCenter(find.byTooltip('시작'));

void main() {
  testWidgets('세로 폰: 위아래 배치, 시계가 남는 폭을 채움', (t) async {
    await _launch(t, const Size(400, 860));
    expect(_body(t).isSideBySide, isFalse);
    expect(_disc(t), greaterThan(300), reason: '예전 고정 260보다 큼');
    final disc = t.getRect(find.byType(PomodoroDiscWidget));
    expect(disc.bottom, lessThanOrEqualTo(_play(t).dy));
    await _teardown(t);
  });

  testWidgets('창이 커지면 시계도 커지고 줄면 작아짐(상한 없음)', (t) async {
    await _launch(t, const Size(1280, 700));
    final small = _disc(t);
    await _teardown(t);
    await _launch(t, const Size(1280, 1100));
    final big = _disc(t);
    expect(big, greaterThan(small + 100));
    expect(big, greaterThan(320), reason: '예전 상한 320을 넘음');
    await _teardown(t);
  });

  testWidgets('가로 폰 844x390, 오늘 측정 패널 펼침: 폭이 모자라 위아래 + 시계 최솟값',
      (t) async {
    // 840 이상이라 서랍과 '오늘 측정' 패널이 함께 나와 타이머 폭이 368뿐
    await _launch(t, const Size(844, 390));
    expect(_body(t).isSideBySide, isFalse);
    expect(_disc(t), TimerBodyLayout.minClock);
    await _teardown(t);
  });

  for (final size in const [Size(844, 390), Size(740, 360)]) {
    testWidgets('가로 폰 ${size.width.toInt()}x${size.height.toInt()}: '
        '시계 왼쪽·조작 오른쪽, 시계 ≥ 최솟값'
        '${size.width >= 840 ? '(패널 접음)' : ''}', (t) async {
      await _launch(t, size);
      if (size.width >= 840) {
        // 오늘 측정 패널을 접으면 좌우 배치가 된다
        await t.tap(find.byTooltip('오늘 측정 접기'));
        await _settle(t);
      }
      expect(_body(t).isSideBySide, isTrue);
      expect(_disc(t), greaterThanOrEqualTo(TimerBodyLayout.minClock));
      final disc = t.getRect(find.byType(PomodoroDiscWidget));
      expect(disc.right, lessThan(_play(t).dx));
      await _teardown(t);
    });
  }
}
