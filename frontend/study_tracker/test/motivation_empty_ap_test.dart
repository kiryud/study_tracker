// issues_1208b AP: 동기부여 문구 기본값은 빈 값. 비어 있으면 대시보드 띠가
// 없고, 문구를 넣으면 보인다. 입력칸에는 '예: …' 힌트만.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';
import 'package:study_tracker/ui/widget/common/motivation_band.dart';

import 'helpers/app_harness.dart';

void main() {
  test('처음 상태의 문구는 빈 값, 띠 보이기는 켜짐', () {
    final st = AppState.initial();
    expect(st.motivationQuote, isEmpty);
    expect(st.showMotivationBand, isTrue);
  });

  testWidgets('처음에는 대시보드 띠 없음, 문구를 넣으면 보이고 비우면 다시 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);
    expect(h.st.motivationQuote, isEmpty);
    expect(find.byType(MotivationBand), findsNothing);

    h.n.updateMotivationBand(quote: '내가 공부하는 이유');
    await AppHarness.settle(t);
    expect(find.byType(MotivationBand), findsOneWidget);
    expect(find.text('내가 공부하는 이유'), findsOneWidget);

    h.n.updateMotivationBand(quote: '  ');
    await AppHarness.settle(t);
    expect(find.byType(MotivationBand), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('설정 문구 입력칸: 비어 있고 힌트가 보임', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    appRouter.go(AppPage.settings.path);
    await AppHarness.settle(t);
    final field = find.widgetWithText(TextField, '동기부여 문구');
    await t.ensureVisible(field);
    await AppHarness.settle(t);
    expect(t.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text(motivationQuoteHints.join('\n')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('나에게 맞추기 마지막 단계: 줄마다 힌트, 비우면 미리보기 띠 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    appRouter.go(AppPage.onboarding.path);
    await AppHarness.settle(t);
    final next = find.byKey(const ValueKey('onb_next'));
    String now() =>
        t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
    for (var i = 0; i < 20 && now() != '공부하는 이유'; i++) {
      await t.tap(next);
      await AppHarness.settle(t);
    }
    expect(now(), '공부하는 이유');
    for (final hint in motivationQuoteHints) {
      expect(find.text(hint), findsOneWidget);
    }
    expect(find.byType(MotivationBand), findsNothing);

    final line0 = find.descendant(
      of: find.byKey(const ValueKey('onb_band_0')),
      matching: find.byType(TextField),
      matchRoot: true,
    );
    await t.enterText(line0, '첫 줄');
    await AppHarness.settle(t);
    expect(find.byType(MotivationBand), findsOneWidget);
    await t.enterText(line0, '');
    await AppHarness.settle(t);
    expect(find.byType(MotivationBand), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
