// 타이머 크기 반응형(2026-12-06 지시): 남는 공간을 시계가 채우고, 높이가 낮고
// 폭이 넉넉하면(가로 폰) 시계 왼쪽·조작 오른쪽으로 좌우 배치.
import 'package:flutter/gestures.dart';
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
  n.setTrackerSubTab(.pomo);
  n.setPomoView(.dial);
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

  for (final size in const [Size(844, 390), Size(740, 360)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('가로 폰 $name: 시계 왼쪽·조작 오른쪽(줄여서), 스크롤 없이 다 보임',
        (t) async {
      await _launch(t, size);
      final body = _body(t);
      expect(body.isSideBySide, isTrue);
      expect(_disc(t), greaterThanOrEqualTo(TimerBodyLayout.minClock));
      final disc = t.getRect(find.byType(PomodoroDiscWidget));
      final play = t.getRect(find.byTooltip('시작'));
      expect(disc.right, lessThan(play.left));
      // 오른쪽 칸을 줄여 넣어서 버튼까지 화면 안에 들어옴
      expect(play.bottom, lessThanOrEqualTo(size.height));
      expect(body.size.height, lessThanOrEqualTo(body.constraints.maxHeight));
      await _teardown(t);
    });
  }

  testWidgets('가로 폰 844x390: 오늘 측정 패널은 숨기지 않고 폭만 줄임', (t) async {
    await _launch(t, const Size(844, 390));
    expect(find.byTooltip('오늘 측정 접기'), findsOneWidget);
    final panel = t.getRect(
      find.ancestor(
        of: find.byTooltip('오늘 측정 접기'),
        matching: find.byType(ListView),
      ),
    );
    expect(panel.width, lessThan(240), reason: '보통 폭(240~300)보다 좁게');
    expect(panel.width, greaterThanOrEqualTo(199), reason: "최소 200(왼쪽 테두리 1 제외)");
    await _teardown(t);
  });

  testWidgets('숫자 시계도 포모도로 원판과 같은 정사각형 칸에 맞춤', (t) async {
    await _launch(t, const Size(400, 860));
    final disc = _disc(t);
    final n = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider.notifier);
    // 같은 배치(포모도로 칸)에서 보기만 카운트다운으로
    n.setPomoView(.countdown);
    await _settle(t);
    final digital = t.getSize(
      find.ancestor(
        of: find.byType(DigitalClockDisplay),
        matching: find.byType(FittedBox),
      ),
    );
    expect(digital.width, closeTo(disc, 0.5));
    await _teardown(t);
  });

  testWidgets('마우스로 끌어도 스크롤(웹·DevicePreview)', (t) async {
    await _launch(t, const Size(400, 860));
    final app = t.widget<MaterialApp>(find.byType(MaterialApp));
    final behavior = app.scrollBehavior!;
    final ctx = t.element(find.byType(TimerBodyLayout));
    expect(behavior.dragDevices, contains(PointerDeviceKind.mouse));
    expect(ScrollConfiguration.of(ctx).dragDevices,
        contains(PointerDeviceKind.mouse));
    await _teardown(t);
  });
}
