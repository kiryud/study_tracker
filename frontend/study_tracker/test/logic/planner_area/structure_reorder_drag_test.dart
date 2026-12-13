// 기능: 구조 편집: 끌어서 순서 바꾸기
// 근거: 근거 못 찾음
// 옮기기 전: test/area_management_stage_c_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이
// 트리, 기간 템플릿 같은 줄 디자인)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, Size size, PlannerSubTab tab) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(tab);
  await AppHarness.settle(t);
  return h;
}

/// 루트부터 깊이 3(4단) 노드의 경로. 예시 데이터에 없으면 null.
List<TreeNode>? _deepPath(NodeTree tree) {
  for (final n in tree.nodes) {
    final a = tree.ancestors(n.id);
    if (a.length == 4 && a.every((x) => !x.hidden && !x.isExpired)) return a;
  }
  return null;
}

void main() {
  testWidgets('구조 편집 끌기: 중간 노드 순서를 바꾸는 동작이 상태에 남는다', (t) async {
    final h = await _open(t, const Size(1280, 800), .areas);
    final path = _deepPath(h.st.tree)!;
    final parent = path[1].id;
    final before = [for (final k in h.st.tree.kidsOf(parent)) k.id];
    expect(before.length, greaterThan(1));
    h.n.reorderTreeKids(parent, 0, before.length);
    expect(
      [for (final k in h.st.tree.kidsOf(parent)) k.id],
      [...before.skip(1), before.first],
    );
    await h.dispose();
  });
}
