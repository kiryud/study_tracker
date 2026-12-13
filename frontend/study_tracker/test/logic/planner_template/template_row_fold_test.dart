// 기능: 기간 템플릿 목록: 트리와 같은 줄, 접기
// 근거: 근거 못 찾음
// 옮기기 전: test/area_management_stage_c_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이
// 트리, 기간 템플릿 같은 줄 디자인)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/planner/views/tree_row.dart';

import '../../helpers/app_harness.dart';

const _sizes = [Size(360, 780), Size(700, 1000), Size(1280, 800)];

Future<AppHarness> _open(WidgetTester t, Size size, PlannerSubTab tab) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(tab);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final size in _sizes) {
    final w = size.width.toInt();

    testWidgets('$w: 기간 템플릿은 트리와 같은 줄, 접으면 한 주가 숨는다', (t) async {
      final h = await _open(t, size, .templates);
      final tpls = h.st.templates;
      expect(tpls, isNotEmpty);
      expect(find.byType(TreeRow), findsNWidgets(tpls.length));
      final first = tpls.first;
      expect(find.text(first.periodText), findsOneWidget);
      final chevron = find.descendant(
        of: find.byKey(ValueKey('tpl_${first.id}')),
        matching: find.byIcon(LucideIcons.chevronDown),
      );
      await t.tap(chevron);
      await AppHarness.settle(t);
      expect(find.text(first.periodText), findsNothing);
      await h.dispose();
    });
  }
}
