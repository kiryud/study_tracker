// 기능: 나에게 맞추기 포모도로 단계: 폭·글자 1.3에서 넘치지 않음
// 근거: spec/decisions.md:64
// 옮기기 전: test/pomodoro_cycle_ah_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AH: 나에게 맞추기 포모도로 단계의 그림은 한 사이클 가로 막대
// 두 줄(휴식 켬: 집중·휴식 비율, 휴식 끔: 합친 길이 한 칸을 집중 색으로).
// 원판은 없고, 색은 설정의 포모도로 색 쌍.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _pomo(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != '포모도로'; i++) {
    await t.tap(find.byKey(const ValueKey('onb_next')));
    await AppHarness.settle(t);
  }
  expect(now(), '포모도로');
  return h;
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.enterText(f, text);
  await AppHarness.settle(t);
}

void main() {
  for (final w in [320.0, 600.0, 840.0, 1280.0]) {
    testWidgets('$w 폭 · 글자 1.3: 넘치지 않음', (t) async {
      final h = await _pomo(t, Size(w, 800));
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      await AppHarness.settle(t);
      await _type(t, 'onb_focus', '999');
      await _type(t, 'onb_break', '1');
      expect(t.takeException(), isNull);
      t.platformDispatcher.clearTextScaleFactorTestValue();
      await h.dispose();
    });
  }
}
