// 뼈대 설계 "노드는 삭제하지 않는다. 지금은 숨기고, 과거를 볼 때는 보인다",
// "숨기기: 지운 것이 아니라 고르기 목록과 보기에서만 빠진다".
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/infinite_header.dart';
import 'package:study_tracker/models/node_tree.dart';

void main() {
  test('v38 → v39: hidden: true는 만든 시각의 hiddenAtMs로, 나머지는 그대로', () {
    final j = migrateAppStateJson({
      'schemaVersion': 38,
      'nodes': [
        {'id': 'A:가', 'parentId': null, 'name': '가', 'createdAtMs': 7},
        {
          'id': 'x',
          'parentId': 'A:가',
          'name': '숨긴 것',
          'createdAtMs': 9,
          'hidden': true,
        },
      ],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final nodes = [
      for (final e in j['nodes'] as List)
        TreeNode.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    expect(nodes[0].hiddenAtMs, isNull);
    expect(nodes[1].hiddenAtMs, 9);
    expect(nodes[1].toJson().containsKey('hidden'), isFalse);
    expect(TreeNode.fromJson(nodes[1].toJson()), nodes[1]);
  });

  test('숨긴 노드와 그 하위: 고르기에서 빠지고, 숨긴 날까지만 보인다', () {
    final base = AppState.initial();
    const day = 700;
    final at = base.dayStartMsOf(day) + 1000;
    final st = base.copyWith(
      nodes: [
        const TreeNode(id: 'A:가', parentId: null, name: '가', createdAtMs: 0),
        TreeNode(
          id: 'p',
          parentId: 'A:가',
          name: '부모',
          createdAtMs: 0,
          hiddenAtMs: at,
          inHeader: true,
        ),
        const TreeNode(
          id: 'k',
          parentId: 'p',
          name: '하위',
          createdAtMs: 0,
          inHeader: true,
        ),
        const TreeNode(
          id: 'o',
          parentId: 'A:가',
          name: '다른 것',
          createdAtMs: 0,
          inHeader: true,
        ),
      ],
    );
    expect(st.isPickableNode('p'), isFalse);
    expect(st.isPickableNode('k'), isFalse);
    expect(st.isPickableNode('o'), isTrue);
    for (final id in ['p', 'k']) {
      expect(st.shownOn(id, day - 30), isTrue);
      expect(st.shownOn(id, day), isTrue);
      expect(st.shownOn(id, day + 1), isFalse);
    }
    expect(st.shownOn('o', day + 1), isTrue);

    // ∞ 보기 머리줄: 숨기기 전 날을 보면 있고, 뒤의 날을 보면 없다
    List<String> heads(int firstDay) => [
      for (final n in InfiniteHeader.visibleKids(
        st.tree,
        'A:가',
        gone: (n) => !st.shownOn(n.id, firstDay),
      ))
        n.id,
    ];
    expect(heads(day - 30), ['p', 'o']);
    expect(heads(day + 1), ['o']);
    expect(
      [for (final n in InfiniteHeader.visibleKids(st.tree, 'A:가')) n.id],
      ['o'],
    );

    // 풀면 돌아온다
    final back = st.copyWith(
      nodes: [
        for (final n in st.tree.nodes) n.id == 'p' ? n.withHidden(null) : n,
      ],
    );
    expect(back.isPickableNode('k'), isTrue);
    expect(back.shownOn('k', day + 1), isTrue);
  });
}
