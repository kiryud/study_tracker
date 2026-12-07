// 타이머 크기 반응형(2026-12-06 지시): 남는 공간을 시계가 채우고, 높이가 낮고
// 폭이 넉넉하면(가로 폰) 시계 왼쪽·조작 오른쪽으로 좌우 배치.
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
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

AppStateNotifier _notifier(WidgetTester t) => ProviderScope.containerOf(
  t.element(find.byType(StudyTrackerApp)),
).read(appStateProvider.notifier);

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

RenderTimerBodyLayout _body(WidgetTester t) =>
    t.renderObject<RenderTimerBodyLayout>(find.byType(TimerBodyLayout));

double _disc(WidgetTester t) => t.getSize(find.byType(PomodoroDiscWidget)).width;

Offset _play(WidgetTester t) => t.getCenter(find.byTooltip('시작'));

Matcher _near(Offset o) => predicate<Offset>(
  (p) => (p - o).distance < 0.5,
  'within 0.5 of $o',
);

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

  for (final size in const [Size(844, 390), Size(780, 360), Size(740, 360)]) {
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

  for (final size in const [Size(844, 390), Size(780, 360), Size(740, 360)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('가로 폰 $name 포모도로: 시계 칸은 높이만 한 정사각형(위아래 여백 고르게), 눈금이 높이에 맞음, LED 같은 중심',
        (t) async {
      await _launch(t, size);
      final bodyRect = t.getRect(find.byType(TimerBodyLayout));
      // 본문 = 앱 바 아래 트래커 몸통 스크롤 영역(위아래 여백 포함)
      final area = t.getRect(
        find
            .ancestor(
              of: find.byType(TimerBodyLayout),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final pager = t.getRect(find.byType(PageView));
      expect(pager.height, closeTo(bodyRect.height, 0.5));
      // 높이만 한 정사각형. 오른쪽 칸 최소 폭이 안 남을 때만(740×360) 폭을 줄임
      final side = math.min(
        pager.height,
        bodyRect.width - TimerBodyLayout.sideGap - TimerBodyLayout.sideMinVisible,
      );
      expect(pager.width, closeTo(side, 0.5));
      final topGap = pager.top - area.top;
      final bottomGap = area.bottom - pager.bottom;
      expect(topGap, lessThanOrEqualTo(8.5), reason: '위 여백 8 이하');
      expect(bottomGap, closeTo(topGap, 0.5), reason: '위아래 여백 같음');
      // 원판은 칸을 채우고 칸 가운데, 눈금 바깥 지름 ≥ 본문 높이 − 16
      final disc = t.getRect(find.byType(PomodoroDiscWidget));
      expect(disc.height, closeTo(side, 0.5));
      final discTop = disc.top - area.top;
      expect(area.bottom - disc.bottom, closeTo(discTop, 0.5), reason: '원판 위아래 여백 같음');
      expect(disc.center.dx, closeTo(pager.center.dx, 0.5));
      expect(disc.center.dy, closeTo(pager.center.dy, 0.5));
      expect(
        PomodoroDiscWidget.tickDiameter(disc.height, fitTicks: true),
        greaterThanOrEqualTo(math.min(side, area.height - 16) - 0.5),
      );
      if (size.width >= 780) {
        expect(side, closeTo(pager.height, 0.5), reason: '780 이상은 높이를 채움');
      }
      // 오른쪽 칸은 남는 폭 전부, 적어도 최소 폭
      expect(
        bodyRect.right - pager.right - TimerBodyLayout.sideGap,
        greaterThanOrEqualTo(TimerBodyLayout.sideMinVisible - 0.5),
      );
      // 오른쪽 칸은 시계 칸 + 간격 뒤에서 몸통 끝까지
      final play = t.getRect(find.byTooltip('시작'));
      expect(play.left, greaterThan(pager.right + TimerBodyLayout.sideGap - 0.5));
      expect(play.right, lessThanOrEqualTo(bodyRect.right + 0.5));

      // LED 보기: 같은 칸, 같은 중심
      _notifier(t).setPomoView(.countdown);
      await _settle(t);
      final led = t.getRect(
        find
            .ancestor(
              of: find.byType(DigitalClockDisplay),
              matching: find.byType(SizedBox),
            )
            .last,
      );
      expect(t.getRect(find.byType(PageView)), pager);
      expect(led.center.dx, closeTo(disc.center.dx, 0.5));
      expect(led.center.dy, closeTo(disc.center.dy, 0.5));
      await _teardown(t);
    });

    testWidgets('가로 폰 $name: 아우라를 꺼도 켜도 원판 크기 같음', (t) async {
      await _launch(t, size);
      _notifier(t).updateTimerSettings(auraEnabled: true);
      await _settle(t);
      final on = t.getRect(find.byType(PomodoroDiscWidget));
      _notifier(t).updateTimerSettings(auraEnabled: false);
      await _settle(t);
      expect(t.getRect(find.byType(PomodoroDiscWidget)), on);
      await _teardown(t);
    });

    testWidgets('가로 폰 $name 스톱워치: 왼쪽(대상·숫자·버튼) 40%, 오른쪽 구간 목록 60%',
        (t) async {
      await _launch(t, size);
      _notifier(t)
        ..setTrackerTarget(null) // 계층별 시간 없이 구간 칸만
        ..setTrackerSubTab(.stopwatch)
        ..startOrTogglePauseTimer();
      await _settle(t);
      // 숫자 칸은 왼쪽 칸 폭을 꽉 채운다
      final left = t.getRect(
        find.ancestor(of: find.byType(DigitalClockDisplay), matching: find.byType(FittedBox)),
      );
      final list = t.getRect(find.byKey(const ValueKey('sw_lap_list')));
      expect(list.width / left.width, closeTo(60 / 40, 0.01));
      expect(list.left - left.right, closeTo(TimerBodyLayout.sideGap, 0.5));
      for (final tip in ['전체 화면', '정지', '일시정지']) {
        final r = t.getRect(find.byTooltip(tip));
        expect(r.right, lessThanOrEqualTo(left.right + 0.5), reason: '$tip은 왼쪽 칸');
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: '$tip이 화면 안');
      }
      expect(t.getRect(find.text('구간 기록')).right, lessThanOrEqualTo(left.right + 0.5));
      // 구간 목록은 위아래로 몸통 높이를 채운다
      expect(list.height, greaterThan(left.height));
      await _teardown(t);
    });
  }

  testWidgets('heightCompact는 높이 480 미만만', (t) async {
    await _launch(t, const Size(1280, 700));
    expect(t.element(find.byType(TimerBodyLayout)).isHeightCompact, isFalse);
    expect(t.widget<TimerBodyLayout>(find.byType(TimerBodyLayout)).clockFirst, isFalse);
    await _teardown(t);
    await _launch(t, const Size(844, 390));
    expect(t.element(find.byType(TimerBodyLayout)).isHeightCompact, isTrue);
    expect(t.widget<TimerBodyLayout>(find.byType(TimerBodyLayout)).clockFirst, isTrue);
    await _teardown(t);
  });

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

  for (final size in const [Size(400, 860), Size(844, 390), Size(740, 360), Size(1280, 800)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('$name: 원판·숫자(세 표시 모두)가 같은 시계 칸의 정중앙', (t) async {
      await _launch(t, size);
      final cell = t.getRect(find.byType(PageView));
      expect(t.getCenter(find.byType(PomodoroDiscWidget)), _near(cell.center));
      for (final skin in NumberSkin.values) {
        _notifier(t)
          ..updateTimerSettings(skin: skin)
          ..setPomoView(.countdown);
        await _settle(t);
        expect(t.getRect(find.byType(PageView)), cell, reason: '$skin: 칸이 그대로');
        expect(t.getCenter(find.byType(DigitalClockDisplay)), _near(cell.center),
            reason: '$skin');
        _notifier(t).setPomoView(.dial);
        await _settle(t);
      }
      await _teardown(t);
    });
  }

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
