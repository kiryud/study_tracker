// 기능: 영역 관리: 폰 가로에서 그래프·구조 편집·템플릿 레이아웃 오류 없음
// 근거: 근거 못 찾음
// 옮기기 전: test/area_management_stage_c_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이
// 트리, 기간 템플릿 같은 줄 디자인)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/planner/views/tree_row.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, Size size, PlannerSubTab tab) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(tab);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('폰 가로(heightCompact): 그래프·구조 편집·템플릿 레이아웃 오류 없음', (t) async {
    final h = await _open(t, const Size(844, 390), .areas);
    expect(t.takeException(), isNull);
    await t.tap(find.text('구조 편집').first);
    await AppHarness.settle(t);
    expect(t.takeException(), isNull);
    h.n.setPlannerSubTab(.templates);
    await AppHarness.settle(t);
    expect(find.byType(TreeRow), findsWidgets);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
