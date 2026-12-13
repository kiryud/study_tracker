// 기능: 동기부여 문구 입력칸 힌트
// 근거: spec/decisions.md:65
// 옮기기 전: test/motivation_hint_ax_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AX: 동기부여 문구 입력칸(설정·나에게 맞추기 8/8) 힌트는 같은
// 회색 한 줄 "노력하기로 한 이유를 적어주세요". '예:' 힌트 없음.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';

import '../../helpers/app_harness.dart';

/// 화면의 모든 입력칸 힌트
List<String> _hints(WidgetTester t) => [
  for (final f in t.widgetList<TextField>(find.byType(TextField)))
    ?f.decoration?.hintText,
];

void main() {
  test('힌트 문장은 하나, 예시·인용 없음', () {
    expect(motivationQuoteHint, '노력하기로 한 이유를 적어주세요');
    expect(motivationQuoteHint.contains('예:'), isFalse);
    expect(motivationQuoteHint.contains('\n'), isFalse);
  });

  for (final size in const [
    Size(320, 700),
    Size(600, 900),
    Size(840, 900),
    Size(1280, 900),
  ]) {
    testWidgets('${size.width.toInt()}: 설정·나에게 맞추기 8/8 힌트가 같은 한 줄', (t) async {
      final h = await AppHarness.launch(t, size: size);
      appRouter.go(AppPage.settings.path);
      await AppHarness.settle(t);
      final field = find.widgetWithText(TextField, '동기부여 문구');
      await t.ensureVisible(field);
      await AppHarness.settle(t);
      final settings = t.widget<TextField>(field).decoration!;
      expect(settings.hintText, motivationQuoteHint);
      expect(settings.hintMaxLines, 1);
      expect(find.text(motivationQuoteHint), findsOneWidget);
      expect(
        _hints(t).where((s) => s.startsWith('예:') && s.contains('"')),
        isEmpty,
      );

      appRouter.go(AppPage.onboarding.path);
      await AppHarness.settle(t);
      final next = find.byKey(const ValueKey('onb_next'));
      String now() =>
          t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
      for (var i = 0; i < 20 && now() != '공부하는 이유'; i++) {
        await t.ensureVisible(next);
        await t.tap(next);
        await AppHarness.settle(t);
      }
      expect(now(), '공부하는 이유');
      final hints = _hints(t);
      expect(hints, [motivationQuoteHint], reason: '첫 줄에 같은 문장 하나');
      expect(hints.any((s) => s.contains('예:')), isFalse);
      // 회색(테마 힌트 색), 한 줄로 그려짐
      final hintText = t.widget<Text>(find.text(motivationQuoteHint));
      expect(hintText.maxLines ?? 1, 1);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
