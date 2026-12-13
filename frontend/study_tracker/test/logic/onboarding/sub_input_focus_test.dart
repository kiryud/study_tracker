// 기능: 나에게 맞추기 4/8: 하위 입력칸 포커스 유지
// 근거: 근거 못 찾음
// 옮기기 전: test/av_fixes_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이·
// 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸
// 포커스 유지.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

  testWidgets('나에게 맞추기 4/8: Enter로 하위를 넣은 뒤에도 입력칸 포커스 유지', (t) async {
    final h = await AppHarness.launch(
      t,
      size: const Size(390, 844),
      overrides: AppHarness.offlineServer,
    );
    appRouter.go(AppPage.onboarding.path);
    await AppHarness.settle(t);
    final next = find.byKey(const ValueKey('onb_next'));
    String now() =>
        t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
    for (var i = 0; i < 20 && now() != '첫 영역 만들기'; i++) {
      await t.tap(next);
      await AppHarness.settle(t);
    }
    Finder field(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(EditableText),
      matchRoot: true,
    );
    await t.enterText(field('onb_area_name'), '새영역');
    await AppHarness.settle(t);
    await t.ensureVisible(find.byKey(const ValueKey('onb_kid_input')));
    await t.enterText(field('onb_kid_input'), '하나');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await AppHarness.settle(t);
    final kid = t.widget<EditableText>(field('onb_kid_input'));
    expect(kid.controller.text, isEmpty, reason: '넣은 뒤 칸은 비워짐');
    expect(kid.focusNode.hasFocus, isTrue, reason: '포커스는 그대로');
    // 바로 다음 하위를 친다
    t.testTextInput.enterText('둘');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await AppHarness.settle(t);
    expect(find.text('하나'), findsWidgets);
    expect(find.text('둘'), findsWidgets);
    expect(kid.focusNode.hasFocus, isTrue);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
