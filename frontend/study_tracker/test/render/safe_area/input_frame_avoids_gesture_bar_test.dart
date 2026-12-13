// 기능: 입력 화면 공통 틀: 아래 제스처 바(인셋)는 피한다
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_input_u_test.dart
//
// 옮기기 전 머리말:
// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

  group('공통 틀', () {
    testWidgets('아래 제스처 바(인셋)는 피한다', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 800));
      t.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(t.view.resetPadding);
      h.n.selectMainTab(.reminder);
      await AppHarness.settle(t);
      await t.tap(find.widgetWithText(TextButton, '루틴'));
      await AppHarness.settle(t);
      final save = t.getRect(find.byKey(const ValueKey('input_save')));
      expect(save.bottom, lessThanOrEqualTo(800 - 34));
    });
  });
}
