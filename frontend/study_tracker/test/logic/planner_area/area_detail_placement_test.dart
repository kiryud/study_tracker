// 기능: 영역 관리: 노드를 누르면 본문 자리에 상세
// 근거: 근거 못 찾음
// 옮기기 전: test/area_management_stage_c_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이
// 트리, 기간 템플릿 같은 줄 디자인)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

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

    testWidgets('$w: 목표 그래프 옆에 늘 붙은 상세 영역이 없고, 노드를 누르면 본문 자리에 상세', (t) async {
      final h = await _open(t, size, .areas);
      expect(find.textContaining('문을 누르면 상세가 열려요'), findsNothing);
      final node = h.st.goalNodes.values.where((n) => n.layer == 1).first;
      final title = find.text(node.title);
      await t.ensureVisible(title.first);
      await t.tap(title.first);
      await AppHarness.settle(t);
      expect(find.text('그래프로 돌아가기'), findsOneWidget);
      expect(find.text('목표 그래프'), findsNothing, reason: '그래프와 나란히 두지 않음');
      await t.tap(find.text('그래프로 돌아가기'));
      await AppHarness.settle(t);
      expect(find.text('목표 그래프'), findsOneWidget);
      await h.dispose();
    });
  }
}
