// 기능: 시각 휠: 모양과 만질 때 동작
// 근거: spec/decisions.md:49, spec/decisions.md:50
// 옮기기 전: test/bi_time_wheel_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BI: 시각 휠은 평소에 값만 보이고 위아래 줄은 비어 있다. 세 칸
// 중 하나를 만지면 세 칸 모두 앞뒤 값이 흐리게 보이고, 도는 것은 만진 칸뿐이다.
// 손을 떼고 멈추면 다시 사라진다. 고른 값 뒤 둥근 바탕 상자는 없다. 높이는
// 세 줄(예전 96보다 낮게)이고 만지기 전후로 바뀌지 않는다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';

import '../../helpers/app_harness.dart';

const _sizes = [
  Size(320, 760),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
];

const _cols = ['ampm', 'hour', 'minute'];

ListWheelScrollView _wheel(WidgetTester t, String key) => t.widget(
  find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(ListWheelScrollView),
  ),
);

List<double> _opacities(WidgetTester t, String prefix) => [
  for (final c in _cols) _wheel(t, '${prefix}_$c').overAndUnderCenterOpacity,
];

double _offset(WidgetTester t, String key) =>
    (_wheel(t, key).controller! as FixedExtentScrollController).offset;

Future<Widget> _app(int minute, ValueChanged<int> onChanged) async =>
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            height: AppWheelPicker.wheelHeight,
            child: AppTimeWheel(
              keyPrefix: 'tw',
              minuteOfDay: minute,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );

void main() {
  test('높이는 세 줄이고 예전(96)보다 낮다', () {
    expect(AppWheelPicker.wheelHeight, AppWheelPicker.itemExtentDefault * 3);
    expect(AppWheelPicker.wheelHeight, lessThan(96));
  });

  testWidgets('평소에는 값만, 만지면 세 칸 모두 앞뒤 값, 도는 것은 만진 칸뿐, 멈추면 숨김', (t) async {
    var value = 4 * 60;
    await t.pumpWidget(await _app(value, (v) => value = v));
    await t.pumpAndSettle();
    expect(_opacities(t, 'tw'), [0, 0, 0]);
    final before = {for (final c in _cols) c: _offset(t, 'tw_$c')};

    // 분 칸을 누른 채 끈다
    final g = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('tw_minute'))),
    );
    await t.pump();
    expect(_opacities(t, 'tw'), [0.35, 0.35, 0.35]);
    await g.moveBy(const Offset(0, -40));
    await t.pump();
    await g.moveBy(const Offset(0, -AppWheelPicker.itemExtentDefault));
    await t.pump();
    expect(_opacities(t, 'tw'), [0.35, 0.35, 0.35]);
    expect(_offset(t, 'tw_minute'), isNot(before['minute']));
    expect(_offset(t, 'tw_ampm'), before['ampm']);
    expect(_offset(t, 'tw_hour'), before['hour']);
    await g.up();
    await t.pumpAndSettle();
    // 손을 떼고 멈추면 다시 값만
    expect(_opacities(t, 'tw'), [0, 0, 0]);
    expect(value ~/ 60, 4);
    expect(value % 60, greaterThan(0));

    // 오전/오후 칸을 만져도 세 칸 모두
    final g2 = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('tw_ampm'))),
    );
    await t.pump();
    expect(_opacities(t, 'tw'), [0.35, 0.35, 0.35]);
    await g2.up();
    await t.pumpAndSettle();
    expect(_opacities(t, 'tw'), [0, 0, 0]);
  });

  testWidgets('고른 값 뒤 둥근 바탕 상자 없음', (t) async {
    await t.pumpWidget(await _app(9 * 60, (_) {}));
    await t.pumpAndSettle();
    final boxes = find.descendant(
      of: find.byType(AppTimeWheel),
      matching: find.byType(DecoratedBox),
    );
    for (final e in boxes.evaluate()) {
      final d = (e.widget as DecoratedBox).decoration;
      expect(d is BoxDecoration && d.color != null, isFalse);
    }
  });

  for (final size in _sizes) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('설정 하루 시작 시각: ${size.width.toInt()} × $scale 높이 고정', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await AppHarness.launch(t, size: size);
        appRouter.go(AppPage.settings.path);
        await AppHarness.settle(t);
        final wheel = find.byKey(const ValueKey('settings_day_start'));
        await t.ensureVisible(wheel);
        await AppHarness.settle(t);
        // 320 × 1.3 설정 화면의 RenderFlex 10px overflow는 전부터 있던 것(BH 보고).
        // 휠을 만져서 새로 생기는 예외만 본다.
        final pre = t.takeException();
        if (pre != null) {
          expect('$pre', contains('overflowed by 10 pixels'));
          expect(size.width, 320);
        }
        expect(t.getSize(wheel).height, AppWheelPicker.wheelHeight);
        expect(_opacities(t, 'settings_day_start'), [0, 0, 0]);
        final below = find.text('∞ 보기 반 칸 모양');
        final y0 = t.getTopLeft(below).dy;
        final g = await t.startGesture(
          t.getCenter(find.byKey(const ValueKey('settings_day_start_hour'))),
        );
        await t.pump();
        expect(_opacities(t, 'settings_day_start'), [0.35, 0.35, 0.35]);
        // 만지는 중에도 높이·아래 줄 자리 그대로
        expect(t.getSize(wheel).height, AppWheelPicker.wheelHeight);
        expect(t.getTopLeft(below).dy, y0);
        await g.up();
        await AppHarness.settle(t);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
