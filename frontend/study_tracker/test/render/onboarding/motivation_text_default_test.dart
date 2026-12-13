// 기능: 동기부여 문구: 기본은 빈 값
// 근거: spec/decisions.md:65
// 옮기기 전: test/motivation_empty_ap_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AP: 동기부여 문구 기본값은 빈 값. 비어 있으면 대시보드 띠가
// 없고, 문구를 넣으면 보인다. 입력칸에는 '예: …' 힌트만.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('설정 문구 입력칸: 비어 있고 힌트가 보임', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    appRouter.go(AppPage.settings.path);
    await AppHarness.settle(t);
    final field = find.widgetWithText(TextField, '동기부여 문구');
    await t.ensureVisible(field);
    await AppHarness.settle(t);
    expect(t.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text(motivationQuoteHint), findsOneWidget);
    await h.dispose();
  });
}
