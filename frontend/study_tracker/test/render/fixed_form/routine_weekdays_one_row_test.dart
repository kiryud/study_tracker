// 기능: 루틴 추가: 요일 7칸은 좁은 폰에서도 한 줄, 폭이 같음
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_input_u_test.dart
//
// 옮기기 전 머리말:
// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

/// 리마인더에서 [button] 묶음(루틴·복습·투두)의 추가 화면을 연다
Future<AppHarness> _open(
  WidgetTester t,
  String button, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.reminder);
  await AppHarness.settle(t);
  final add = find.widgetWithText(TextButton, button);
  await t.ensureVisible(add);
  await AppHarness.settle(t);
  await t.tap(add);
  await AppHarness.settle(t);
  return h;
}

void main() {
  tearDown(resetTestClock);

  group('루틴', () {
    testWidgets('요일 7칸은 좁은 폰에서도 한 줄에 모두, 폭이 같음', (t) async {
      await _open(t, '루틴', size: const Size(320, 700));
      final rects = [
        for (var d = 0; d < 7; d++)
          t.getRect(find.byKey(ValueKey('routine_day_$d'))),
      ];
      for (final r in rects) {
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(320));
        expect(r.width, closeTo(rects.first.width, 0.5));
      }
    });
  });
}
