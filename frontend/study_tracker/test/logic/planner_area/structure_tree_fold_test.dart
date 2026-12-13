// 기능: 구조 편집: 전체 깊이 트리, 접고 펴기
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
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/ui/pages/planner/views/tree_row.dart';

import '../../helpers/app_harness.dart';

const _sizes = [Size(360, 780), Size(700, 1000), Size(1280, 800)];

Finder _row(String id) => find.byKey(ValueKey('timer_row_$id'));

Future<void> _tapIn(WidgetTester t, String id, IconData icon) async {
  // 트리 줄은 화면 위쪽에 있어 스크롤하지 않고 누른다(ensureVisible은 줄을
  // 목록 맨 위로 올려 앱 바 밑으로 밀어 넣는다).
  await t.tap(find.descendant(of: _row(id), matching: find.byIcon(icon)));
  await AppHarness.settle(t);
}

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
  for (final size in _sizes) {
    final w = size.width.toInt();

    testWidgets('$w: 구조 편집은 전체 깊이 트리, 중간 노드도 접고 편다', (t) async {
      final h = await _open(t, size, .areas);
      await t.tap(find.text('구조 편집').first);
      await AppHarness.settle(t);
      final path = _deepPath(h.st.tree);
      expect(path, isNotNull, reason: '예시 데이터에 4단 경로가 있어야 함');
      final [root, mid, sub, leaf] = path!;
      // 처음엔 영역만 펼침: 깊이 1까지 보임
      expect(_row(root.id), findsOneWidget);
      expect(_row(mid.id), findsOneWidget);
      expect(_row(sub.id), findsNothing);
      // 중간 노드 펼치기 → 그 아래 → 또 그 아래
      await _tapIn(t, mid.id, LucideIcons.chevronRight);
      expect(_row(sub.id), findsOneWidget);
      await _tapIn(t, sub.id, LucideIcons.chevronRight);
      expect(_row(leaf.id), findsOneWidget);
      // 들여쓰기: 깊이마다 한 단계
      final x = [
        for (final n in path)
          t
              .getTopLeft(
                find.descendant(of: _row(n.id), matching: find.text(n.name)),
              )
              .dx,
      ];
      for (var k = 1; k < 4; k++) {
        expect(x[k] - x[k - 1], closeTo(TreeRow.indent, 0.5));
      }
      // 중간 노드 접으면 하위가 모두 숨는다
      await _tapIn(t, mid.id, LucideIcons.chevronDown);
      expect(_row(sub.id), findsNothing);
      expect(_row(leaf.id), findsNothing);
      // 중간 노드에도 옮기기 메뉴
      await _tapIn(t, mid.id, LucideIcons.ellipsis);
      expect(find.text('옮기기'), findsOneWidget);
      await h.dispose();
    });
  }
}
