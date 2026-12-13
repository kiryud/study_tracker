// 기능: 시각 휠: 고른 값 뒤 둥근 바탕 상자 없음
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
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';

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
}
