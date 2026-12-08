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

  test('접으면 하위가 묶음 열 하나, 행 수는 그대로', () {
    final h = InfiniteHeader.build(t, roots(t), const {'N:eng': true});
    expect(h.rows, 5);
    final a = h.areas.first;
    final bundle = a.cols.indexOf(const HeaderCol(.bundle, 'eng'));
    expect(bundle, greaterThan(0));
    for (final id in ['gr', 'ec', 'tense']) {
      expect(a.colOfNode[id], bundle);
    }
    expect(a.boxes.where((b) => b.nodeId == 'tense'), isEmpty);
    // 영역 접기 키는 예전 그대로 'A:<이름>'
    final h2 = InfiniteHeader.build(t, roots(t), const {'A:공부': true});
    expect(h2.areas.first.cols, const [
      HeaderCol(.fold, 'A:공부'),
      HeaderCol(.bundle, 'A:공부'),
    ]);
  });

  test('보이는 하위가 없는 영역은 영역 칸 아래 이름 없는 줄 하나', () {
    final a = InfiniteHeader.build(t, roots(t), const {}).areas.last;
    expect(a.cols, const [HeaderCol(.line, 'A:운동')]);
    final line = a.boxes.firstWhere((b) => b.kind == .line);
    expect((line.row, line.rowSpan, line.title), (1, 4, ''));
  });

  test('노드가 없으면 빈 머리줄(오류 없음)', () {
    final h = InfiniteHeader.build(NodeTree(const []), const [], const {});
    expect(h.rows, 2);
    expect(h.areas, isEmpty);
  });
}
