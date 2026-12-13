// 기능: 입력 화면 공통 틀: 버튼 고정, 줄바꿈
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

  group('공통 틀', () {
    testWidgets('버튼은 아래에 고정 [취소][저장], 내용만 스크롤', (t) async {
      await _open(t, '루틴');
      final bar = t.getRect(find.byKey(const ValueKey('input_buttons')));
      final cancel = t.getRect(find.byKey(const ValueKey('input_cancel')));
      final save = t.getRect(find.byKey(const ValueKey('input_save')));
      expect(cancel.left, lessThan(save.left), reason: '[취소][저장] 순서');
      // 하단 내비 바로 위(본문 맨 아래)
      final body = t.getRect(find.byType(SingleChildScrollView).last);
      expect(bar.top, greaterThanOrEqualTo(body.bottom - 1));
      expect(bar.bottom, greaterThan(844 * 0.75));
    });
  });
}
