// issues_1208 L-1: ∞ 보기 머리줄을 트리에서 계산
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/infinite_header.dart';
import 'package:study_tracker/models/node_tree.dart';

TreeNode _n(String id, String? p, String name, {bool show = true, int o = 0}) =>
    TreeNode(
      createdAtMs: 0,
      id: id,
      parentId: p,
      name: name,
      inHeader: show,
      order: o,
    );

void main() {
  // 수학 › 개념 › 극한, 영어 › 문법 › 개념 › 시제(같은 이름 '개념'이 다른 행)
  final t = NodeTree([
    _n('A:공부', null, '공부'),
    _n('math', 'A:공부', '수학', o: 0),
    _n('mc', 'math', '개념'),
    _n('lim', 'mc', '극한'),
    _n('eng', 'A:공부', '영어', o: 1),
    _n('gr', 'eng', '문법'),
    _n('ec', 'gr', '개념'),
    _n('tense', 'ec', '시제'),
    _n('A:운동', null, '운동'),
  ]);
  List<TreeNode> roots(NodeTree t) => t.roots;

  test('행 수 = 영역 행 + 보이는 노드가 가장 많은 경로', () {
    final h = InfiniteHeader.build(t, roots(t), const {});
    expect(h.rows, 5);
  });

  test('줄은 가장 깊은 보이는 노드, 맨 아래 행까지 늘어남. 중간은 아래 열을 걸침', () {
    final a = InfiniteHeader.build(t, roots(t), const {}).areas.first;
    HeaderBox box(String id, HeaderBoxKind k) =>
        a.boxes.firstWhere((b) => b.nodeId == id && b.kind == k);
    final lim = box('lim', .line);
    expect((lim.row, lim.rowSpan), (3, 2), reason: '줄이 남는 행을 채움');
    final tense = box('tense', .line);
    expect((tense.row, tense.rowSpan), (4, 1));
    expect(box('mc', .mid).row, 2);
    expect(box('ec', .mid).row, 3, reason: '같은 이름이 가지마다 다른 행');
    // 영역은 1행, 자기 열 전부를 걸침
    final area = box('A:공부', .area);
    expect((area.row, area.firstCol, area.lastCol), (0, 0, a.cols.length - 1));
    // 수학 칸은 수학 아래 열(접기 칸 포함)만
    final m = box('math', .mid);
    expect(a.cols[m.firstCol], const HeaderCol(.fold, 'math'));
    expect(a.cols[m.lastCol], const HeaderCol(.line, 'lim'));
    // 접기 버튼은 접기 칸 위, 자기 다음 행부터 끝까지
    final f = box('math', .fold);
    expect((f.row, f.rowSpan, f.firstCol), (2, 3, m.firstCol));
  });

  test('숨긴 노드는 칸이 없고 자식이 보이는 조상 바로 아래 행에', () {
    final t2 = NodeTree([
      for (final n in t.nodes) n.id == 'gr' ? n.copyWith(inHeader: false) : n,
    ]);
    final a = InfiniteHeader.build(t2, roots(t2), const {}).areas.first;
    expect(a.boxes.where((b) => b.nodeId == 'gr'), isEmpty);
    expect(
      a.boxes.firstWhere((b) => b.nodeId == 'ec' && b.kind == .mid).row,
      2,
    );
    // 숨긴 노드의 계획은 가장 가까운 보이는 조상(영어)의 접기 칸에
    expect(a.cols[a.colOfNode['gr']!], const HeaderCol(.fold, 'eng'));
    expect(a.cols[a.colOfNode['tense']!], const HeaderCol(.line, 'tense'));
  });

  test('줄보다 깊은 노드의 계획은 그 줄에', () {
    final t3 = NodeTree([...t.nodes, _n('deep', 'lim', '수열 극한', show: false)]);
    final a = InfiniteHeader.build(t3, roots(t3), const {}).areas.first;
    expect(a.cols[a.colOfNode['deep']!], const HeaderCol(.line, 'lim'));
  });

  test('접으면 하위까지 1칸 열 하나(막대 없음), 행 수는 그대로', () {
    final h = InfiniteHeader.build(t, roots(t), const {'N:eng': true});
    expect(h.rows, 5);
    final a = h.areas.first;
    // 가운데 단계: 접기 칸 + 하위 열들이 접은 열 하나로
    final folded = a.cols.indexOf(const HeaderCol(.foldedLine, 'eng'));
    expect(folded, greaterThan(0));
    expect(a.cols.where((c) => c.nodeId == 'eng'), hasLength(1));
    expect(a.cols[folded].drawsBars, isFalse);
    expect(a.cols[folded].hasCells, isFalse);
    for (final id in ['eng', 'gr', 'ec', 'tense']) {
      expect(a.colOfNode[id], folded);
    }
    expect(a.boxes.where((b) => b.nodeId == 'tense'), isEmpty);
    // 영역 접기 키는 예전 그대로 'A:<이름>'. 영역을 접으면 주차 열만 남는다
    final h2 = InfiniteHeader.build(t, roots(t), const {'A:공부': true});
    expect(h2.areas.first.cols, const [HeaderCol(.foldedArea, 'A:공부')]);
    expect(h2.areas.first.cols.single.drawsBars, isFalse);
  });

  // issues_1208b AR: 아래 단계에 노드가 없으면 빈 칸 없이 위 칸이 병합된다
  void expectNoBlank(AreaHeader a) {
    for (final b in a.boxes.where((b) => b.kind != .fold)) {
      expect(b.title, isNotEmpty, reason: '${b.kind} ${b.nodeId}');
    }
  }

  test('보이는 하위가 없는 영역은 영역 칸이 맨 아래까지 병합(빈 줄 칸 없음)', () {
    final h = InfiniteHeader.build(t, roots(t), const {});
    final a = h.areas.last;
    expect(a.cols, const [HeaderCol(.line, 'A:운동')]);
    expect(a.boxes, hasLength(1));
    final area = a.boxes.single;
    expect(
      (area.kind, area.row, area.rowSpan, area.title),
      (HeaderBoxKind.area, 0, h.rows, '운동'),
    );
    expect(a.colOfNode['A:운동'], 0);
  });

  // issues_1208b BC: 머리는 최소 3행(이전: 2행)
  test('얕은 영역만 있어도 3행, 하위 없는 영역은 한 칸', () {
    final t2 = NodeTree([
      _n('A:x', null, 'x'),
      _n('k', 'A:x', 'k'),
      _n('A:y', null, 'y'),
    ]);
    final h = InfiniteHeader.build(t2, t2.roots, const {});
    expect(h.rows, 3);
    final y = h.areas.last;
    expect(y.boxes.single.rowSpan, 3);
    expectNoBlank(h.areas.first);
    expectNoBlank(y);
  });

  test('하위를 모두 숨긴 영역도 한 칸, 숨긴 하위 계획은 영역 열로', () {
    final t2 = NodeTree([
      _n('A:x', null, 'x'),
      _n('k', 'A:x', 'k', show: false),
      _n('A:deep', null, 'deep'),
      _n('d1', 'A:deep', 'd1'),
      _n('d2', 'd1', 'd2'),
    ]);
    final h = InfiniteHeader.build(t2, t2.roots, const {});
    expect(h.rows, 3);
    final x = h.areas.first;
    expect(x.boxes.single.rowSpan, 3);
    expect(x.colOfNode['k'], 0);
  });

  test('가운데 단계가 비면 아래 줄 칸이 그 행까지 병합(빈 칸 없음)', () {
    final h = InfiniteHeader.build(t, roots(t), const {});
    // 영어 경로가 가장 깊어(공부 › 영어 › 문법 › 개념 › 시제) 5행.
    // 수학 경로는 한 단계 얕아 극한 줄이 아래 빈 단계까지 병합된다.
    expect(h.rows, 5);
    for (final a in h.areas) {
      expectNoBlank(a);
    }
    for (final b in h.areas.first.boxes.where((b) => b.kind == .line)) {
      expect(b.row + b.rowSpan, h.rows);
    }
    final lim = h.areas.first.boxes.firstWhere((b) => b.nodeId == 'lim');
    expect((lim.row, lim.rowSpan), (3, 2));
  });

  test('노드가 없으면 빈 머리줄 3행(오류 없음)', () {
    final h = InfiniteHeader.build(NodeTree(const []), const [], const {});
    expect(h.rows, 3);
    expect(h.areas, isEmpty);
  });
}
