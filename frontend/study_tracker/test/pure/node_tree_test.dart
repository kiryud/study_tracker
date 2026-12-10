// 1층 노드 트리: 기간 물려받기, 상위 넘김 처리, 하위 밖 경고 (rework_plan 3장 1번)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/node_tree.dart';
import '../helpers/test_data.dart';

/// 영역(기간 없음) › 학년도(100~199) › 과목(기간 없음) › 세부(기간 없음)
///                                 › 과목2(120~150)
NodeTree _tree() => NodeTree(const [
  TreeNode(createdAtMs: 0, id: 'A:수능', parentId: null, name: '수능'),
  TreeNode(
    createdAtMs: 0,
    id: 'y',
    parentId: 'A:수능',
    name: '28학년도',
    startDay: 100,
    endDay: 199,
  ),
  TreeNode(createdAtMs: 0, id: 'sub', parentId: 'y', name: '수학', order: 0),
  TreeNode(createdAtMs: 0, id: 'leaf', parentId: 'sub', name: '개념'),
  TreeNode(
    createdAtMs: 0,
    id: 'sub2',
    parentId: 'y',
    name: '국어',
    order: 1,
    startDay: 120,
    endDay: 150,
  ),
  TreeNode(createdAtMs: 0, id: 'A:운동', parentId: null, name: '운동', order: 1),
  TreeNode(createdAtMs: 0, id: 'gym', parentId: 'A:운동', name: '근력'),
]);

void main() {
  group('조회', () {
    test('하위는 순서대로, 숨긴 것은 빼고', () {
      final t = NodeTree([
        ..._tree().nodes,
        const TreeNode(
          createdAtMs: 0,
          id: 'h',
          parentId: 'y',
          name: '숨김',
          order: 2,
          hiddenAtMs: 5,
        ),
      ]);
      expect(t.kidsOf('y').map((n) => n.id), ['sub', 'sub2']);
      expect(t.allKidsOf('y').map((n) => n.id), ['sub', 'sub2', 'h']);
      expect(t.roots.map((n) => n.id), ['A:수능', 'A:운동']);
    });

    test('경로·루트·하위 여부', () {
      final t = _tree();
      expect(t.pathOf('leaf'), '수능 › 28학년도 › 수학 › 개념');
      expect(t.pathOf('leaf', from: 'y'), '수학 › 개념');
      expect(t.rootOf('leaf')!.id, 'A:수능');
      expect(t.isDescendant('leaf', 'y'), isTrue);
      expect(t.isDescendant('leaf', 'leaf'), isTrue);
      expect(t.isDescendant('gym', 'y'), isFalse);
      expect(t.descendants('y').map((n) => n.id), ['sub', 'leaf', 'sub2']);
    });

    test('깊이 제한 없음', () {
      var nodes = <TreeNode>[];
      final (out, leaf) = NodeTree(nodes).ensurePath(
        ['영역', '1', '2', '3', '4', '5', '6'],
        nowMs: 0,
        leafId: 'deep',
      );
      nodes = out;
      final t = NodeTree(nodes);
      expect(t.ancestors(leaf).length, 7);
      expect(t.pathOf('deep'), '영역 › 1 › 2 › 3 › 4 › 5 › 6');
    });
  });

  group('기간 물려받기', () {
    test('자기 기간이 있으면 자기 것', () {
      final p = _tree().effectivePeriod('sub2')!;
      expect((p.s, p.e, p.by), (120, 150, 'sub2'));
    });

    test('없으면 가장 가까운 기간 있는 상위 것(중간 노드 건너뜀)', () {
      final p = _tree().effectivePeriod('leaf')!;
      expect((p.s, p.e, p.by), (100, 199, 'y'));
    });

    test('상위 어디에도 없으면 무기한(null)', () {
      expect(_tree().effectivePeriod('gym'), isNull);
      expect(_tree().effectivePeriod('A:수능'), isNull);
    });

    test('상위 기간은 바로 위 노드가 따르는 기간', () {
      final t = _tree();
      expect(t.parentPeriod('leaf')!.by, 'y');
      expect(t.parentPeriod('y'), isNull, reason: '영역에 기간 없음');
      expect(t.parentPeriod('A:수능'), isNull, reason: '루트');
    });

    test('자기 기간을 지우면 다시 물려받음', () {
      final r = _tree().setPeriod('sub2', null) as PeriodApplied;
      final p = NodeTree(r.nodes).effectivePeriod('sub2')!;
      expect(p.by, 'y');
    });
  });

  group('상위 기간 넘김', () {
    test('안쪽이면 그대로 적용', () {
      final r = _tree().setPeriod('leaf', (s: 110, e: 130));
      expect(r, isA<PeriodApplied>());
      final t = NodeTree((r as PeriodApplied).nodes);
      expect(t.ownPeriod('leaf'), (s: 110, e: 130));
    });

    test('넘으면 적용하지 않고 물어봄(상위 기간과 고른 기간을 알려 줌)', () {
      final t = _tree();
      final r = t.setPeriod('leaf', (s: 90, e: 130));
      expect(r, isA<PeriodExceedsParent>());
      final ask = r as PeriodExceedsParent;
      expect(ask.wanted, (s: 90, e: 130));
      expect((ask.parent.s, ask.parent.e, ask.parent.by), (100, 199, 'y'));
      expect(t.ownPeriod('leaf'), isNull, reason: '바꾸지 않음');
    });

    test('끝만 넘어도 물어봄', () {
      expect(
        _tree().setPeriod('leaf', (s: 150, e: 210)),
        isA<PeriodExceedsParent>(),
      );
    });

    test('상위에 기간이 없으면 무엇이든 적용', () {
      expect(_tree().setPeriod('gym', (s: 0, e: 9999)), isA<PeriodApplied>());
      expect(_tree().setPeriod('y', (s: 0, e: 9999)), isA<PeriodApplied>());
    });

    test('상위까지 늘리기: 기간 있는 상위만 넓어지고 이 노드에 고른 기간', () {
      final nodes = _tree().widenAncestors('leaf', (s: 90, e: 210));
      final t = NodeTree(nodes);
      expect(t.ownPeriod('y'), (s: 90, e: 210));
      expect(t.ownPeriod('sub'), isNull, reason: '기간 없던 중간 노드는 그대로');
      expect(t.ownPeriod('A:수능'), isNull, reason: '기간 없던 영역은 그대로');
      expect(t.ownPeriod('leaf'), (s: 90, e: 210));
    });

    test('상위까지 늘리기: 한쪽만 넘으면 그쪽만 넓어짐', () {
      final t = NodeTree(_tree().widenAncestors('leaf', (s: 150, e: 210)));
      expect(t.ownPeriod('y'), (s: 100, e: 210));
    });

    test('상위 기간 안으로 맞추기', () {
      final t = NodeTree(_tree().clampToParent('leaf', (s: 90, e: 130)));
      expect(t.ownPeriod('leaf'), (s: 100, e: 130));
      expect(t.ownPeriod('y'), (s: 100, e: 199), reason: '상위는 그대로');
    });

    test('고른 기간이 통째로 밖이어도 상위 안으로 들어옴', () {
      final after = NodeTree(_tree().clampToParent('leaf', (s: 250, e: 300)));
      expect(after.ownPeriod('leaf'), (s: 199, e: 199));
      final before = NodeTree(_tree().clampToParent('leaf', (s: 10, e: 20)));
      expect(before.ownPeriod('leaf'), (s: 100, e: 100));
    });
  });

  group('구조 바꾸기(구조 편집)', () {
    test('같은 부모 안 순서 바꾸기: 뒤로·앞으로, 다른 부모는 그대로', () {
      final t = _tree();
      final back = NodeTree(t.reorderKids('y', 0, 2));
      expect(back.kidsOf('y').map((n) => n.id), ['sub2', 'sub']);
      final front = NodeTree(back.reorderKids('y', 1, 0));
      expect(front.kidsOf('y').map((n) => n.id), ['sub', 'sub2']);
      expect(back.kidsOf('sub').map((n) => n.id), ['leaf']);
      expect(back.roots.map((n) => n.id), ['A:수능', 'A:운동']);
      // 범위 밖 번호는 그대로
      expect(t.reorderKids('y', 5, 0), same(t.nodes));
    });

    test('중간 노드를 다른 부모 아래 끝으로: 하위도 따라온다', () {
      final t = _tree();
      final r = t.moveUnder('sub', 'sub2');
      expect(r, isA<NodeMoved>());
      final m = NodeTree((r as NodeMoved).nodes);
      expect(m.kidsOf('y').map((n) => n.id), ['sub2']);
      expect(m.kidsOf('sub2').map((n) => n.id), ['sub']);
      expect(m.pathOf('leaf'), '수능 › 28학년도 › 국어 › 수학 › 개념');
    });

    test('옮길 수 없는 까닭', () {
      final t = _tree();
      NodeMoveBlock? why(String id, String to) => switch (t.moveUnder(id, to)) {
        NodeMoveBlocked(:final reason) => reason,
        NodeMoved() => null,
      };
      expect(why('A:수능', 'gym'), NodeMoveBlock.isArea);
      expect(why('y', 'leaf'), NodeMoveBlock.intoItself);
      expect(why('sub', 'sub'), NodeMoveBlock.intoItself);
      expect(why('sub', 'y'), NodeMoveBlock.sameParent);
      expect(why('sub', '없음'), NodeMoveBlock.missing);
      // 자기 기간(120~150)이 있는 노드를 기간 없는 영역으로는 옮길 수 있고,
      expect(why('sub2', 'A:운동'), isNull);
      // 기간이 좁은 곳(120~150) 아래로 기간 넓은(100~199) 노드는 못 옮긴다
      final narrow = NodeTree([
        ...t.nodes,
        const TreeNode(
          createdAtMs: 0,
          id: 'z',
          parentId: 'A:운동',
          name: '넓음',
          order: 5,
          startDay: 100,
          endDay: 199,
        ),
      ]);
      expect(
        (narrow.moveUnder('z', 'sub2') as NodeMoveBlocked).reason,
        NodeMoveBlock.outsideParentPeriod,
      );
    });
  });

  group('하위 밖 경고', () {
    test('자기 기간 밖의 하위 노드를 알려 줌', () {
      final r = _tree().setPeriod('y', (s: 100, e: 140)) as PeriodApplied;
      final t = NodeTree(r.nodes);
      expect(t.descendantsOutside('y').map((n) => n.id), ['sub2']);
    });

    test('모두 안쪽이거나 자기 기간이 없으면 경고 없음', () {
      expect(_tree().descendantsOutside('y'), isEmpty);
      expect(_tree().descendantsOutside('sub'), isEmpty);
    });
  });

  group('예시 트리(목업)', skip: needsSeedFile, () {
    late final t = NodeTree(TestData.seedNodes());

    test('줄은 모두 같은 id의 트리 노드를 가리킴', () {
      for (final l in TestData.seedLanesRaw()) {
        expect(t.contains(l.id), isTrue, reason: l.id);
      }
    });

    test('27·28학년도 수능 기간, 줄은 학년도 기간을 물려받음', () {
      expect(t.pathOf('kor27'), '수능 › 27학년도 수능 › 국어 › 독서·문학');
      expect(t.effectivePeriod('kor27')!.by, 'n27');
      expect(t.effectivePeriod('math')!.by, 'n28');
      expect(t.effectivePeriod('gym'), isNull);
      expect(t.areaSegments('수능').map((x) => x.id), ['n27', 'n28']);
      expect(t.areaSegments('입시').map((x) => x.id), ['A:입시']);
    });
  });

  test('부모가 서로를 가리키는(고리) 저장본에서도 하위 찾기가 끝남', () {
    final t = NodeTree(const [
      TreeNode(createdAtMs: 0, id: 'a', parentId: 'b', name: 'A'),
      TreeNode(createdAtMs: 0, id: 'b', parentId: 'a', name: 'B'),
      TreeNode(createdAtMs: 0, id: 'c', parentId: 'b', name: 'C'),
    ]);
    expect({for (final n in t.descendants('a')) n.id}, {'b', 'c'});
    expect(t.ancestors('c').length, lessThanOrEqualTo(3));
  });
}
