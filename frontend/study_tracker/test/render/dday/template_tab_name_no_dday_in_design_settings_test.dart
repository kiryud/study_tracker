// 기능: 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:534, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:536, spec/decisions.md:96, spec/decisions.md:98, spec/decisions.md:99
// 옮기기 전: test/calendar_marks_l4_test.dart
//
// 옮기기 전 머리말:
// issues_1208 L-4 → issues_1208b AT-2: 템플릿 탭에서 날짜 항목·D-day를 넣고
// 고치고 지운다. 플래너 디자인 설정에는 더 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.templates);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('탭 이름은 템플릿, 플래너 디자인 설정에는 D-day·반복 일정이 없다', (t) async {
    final h = await _open(t);
    expect(find.text('템플릿'), findsWidgets);
    expect(find.byKey(const ValueKey('item_add')), findsOneWidget);
    appRouter.go(AppPage.plannerDesign.path);
    await AppHarness.settle(t);
    expect(find.text('반복 일정'), findsNothing);
    expect(find.text('D-day 추가'), findsNothing);
    await h.dispose();
  });
}
