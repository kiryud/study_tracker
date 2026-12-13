// 기능: 나에게 맞추기 4/8 하위 노드 3개까지
// 근거: spec/decisions.md:62
// 옮기기 전: test/onboarding_kids_ay_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AY: 나에게 맞추기 4/8 하위 노드는 3개까지. 다 차면 입력칸·추가
// 버튼 비활성 + 회색 한 줄 안내, 하나 지우면 다시 입력할 수 있고 안내는 사라짐.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';

import '../../helpers/app_harness.dart';

final _next = find.byKey(const ValueKey('onb_next'));
final _limit = find.byKey(const ValueKey('onb_kid_limit'));

Future<AppHarness> _openArea(
  WidgetTester t,
  Size size, {
  double textScale = 1,
}) async {
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final h = await AppHarness.launch(
    t,
    size: size,
    overrides: AppHarness.offlineServer,
  );
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != '첫 영역 만들기'; i++) {
    await t.ensureVisible(_next);
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  expect(now(), '첫 영역 만들기');
  return h;
}

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(EditableText),
  matchRoot: true,
);

Future<void> _addKid(WidgetTester t, String name) async {
  await t.ensureVisible(find.byKey(const ValueKey('onb_kid_input')));
  await AppHarness.settle(t);
  await t.enterText(_field('onb_kid_input'), name);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await AppHarness.settle(t);
}

bool _inputEnabled(WidgetTester t) =>
    t.widget<TextField>(find.byKey(const ValueKey('onb_kid_input'))).enabled ??
    true;

bool _addEnabled(WidgetTester t) =>
    t.widget<IconButton>(find.byKey(const ValueKey('onb_kid_add'))).onPressed !=
    null;

void main() {
  for (final size in const [
    Size(320, 700),
    Size(600, 900),
    Size(840, 900),
    Size(1280, 900),
    Size(844, 390), // 폰 가로
  ]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()} ×$scale: 3개에서 막히고 하나 지우면 풀림',
        (t) async {
          final h = await _openArea(t, size, textScale: scale);
          await t.enterText(_field('onb_area_name'), '새영역');
          await AppHarness.settle(t);
          for (final n in ['하나', '둘']) {
            await _addKid(t, n);
          }
          expect(_inputEnabled(t), isTrue);
          expect(_limit, findsNothing);
          await _addKid(t, '셋');
          // 3개: 입력칸·추가 버튼 비활성 + 안내 한 줄
          expect(_inputEnabled(t), isFalse);
          expect(_addEnabled(t), isFalse);
          expect(_limit, findsOneWidget);
          // 꺼진 입력칸 대신 다른 입력칸(영역 이름)으로 포커스가 옮겨 가지 않음
          expect(
            t
                .widgetList<EditableText>(find.byType(EditableText))
                .where((e) => e.focusNode.hasFocus),
            isEmpty,
          );
          final note = t.widget<Text>(_limit);
          expect(note.data, onboardingKidsLimitNote);
          expect(note.maxLines, 1);
          expect(note.overflow, TextOverflow.ellipsis);
          // 입력칸 바로 아래
          expect(
            t.getRect(_limit).top,
            greaterThanOrEqualTo(
              t.getRect(find.byKey(const ValueKey('onb_kid_input'))).bottom,
            ),
          );
          for (var i = 0; i < 3; i++) {
            expect(find.byKey(ValueKey('onb_kid_row_$i')), findsOneWidget);
          }
          expect(find.byKey(const ValueKey('onb_kid_row_3')), findsNothing);
          // 하나 지우면 다시 입력 가능, 안내 사라짐
          final del = find.byKey(const ValueKey('onb_kid_del_1'));
          await t.ensureVisible(del);
          await AppHarness.settle(t);
          await t.tap(del);
          await AppHarness.settle(t);
          expect(_inputEnabled(t), isTrue);
          expect(_addEnabled(t), isTrue);
          expect(_limit, findsNothing);
          await _addKid(t, '넷');
          expect(_limit, findsOneWidget);
          expect(t.takeException(), isNull);
          await h.dispose();
        },
      );
    }
  }
}
