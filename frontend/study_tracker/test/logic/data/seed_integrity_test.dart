// 기능: 예시 데이터가 앱 데이터 규칙과 맞는지
// 근거: CLAUDE.md:59
// 옮기기 전: test/unit/seed_integrity_test.dart
//
// 옮기기 전 머리말:
// 예시 데이터(assets/seed/app_state_seed.json)가 앱의 데이터 규칙과 맞는지
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_data.dart';

void main() {
  final st = TestData.seedState();

  test('모든 끝 노드(하위가 없는 노드)에 줄이 있음', () {
    final laneIds = {for (final l in st.lanes) l.id};
    final leaves = [
      for (final n in st.tree.nodes)
        if (st.tree.allKidsOf(n.id).isEmpty && !n.isRoot) n.id,
    ];
    expect([
      for (final id in leaves)
        if (!laneIds.contains(id)) id,
    ], isEmpty);
  });

  test('1층 목표 노드는 같은 이름의 트리 노드가 있으면 그 노드를 가리킴', () {
    final byName = <String, List<String>>{};
    for (final n in st.tree.nodes) {
      byName.putIfAbsent(n.name, () => []).add(n.id);
    }
    final wrong = [
      for (final g in st.goalNodes.values)
        if (g.layer == 1 && byName.containsKey(g.title))
          if (!byName[g.title]!.contains(g.nodeIdInTree)) g.id,
    ];
    expect(wrong, isEmpty);
  });

  test('투두 계획은 있는 투두와 줄을 가리킴', () {
    final wrong = [
      for (final b in st.bars)
        if (b.todoId != null)
          if (!st.todos.any((t) => t.id == b.todoId) ||
              st.laneById(b.laneId) == null)
            b.id,
    ];
    expect(wrong, isEmpty);
    expect(st.bars.where((b) => b.todoId != null), isNotEmpty);
  });
}
