// ∞ 보기 머리줄(issues_1208 L-1). 저장하지 않고 트리에서 매번 계산한다.
//
// - 1행은 영역(루트). 그 아래 행은 '머리줄에 보이기'(TreeNode.inHeader)를 켠
//   노드로 채운다. 숨긴 노드는 칸이 없고, 그 자식은 가장 가까운 보이는 조상
//   바로 아래 행에 붙는다.
// - 각 경로의 가장 깊은 보이는 노드가 줄(맨 아래 칸)이다. 줄은 자기 행부터 맨
//   아래 행까지 늘어난다(줄은 늘 맨 아래에 붙는다).
// - 보이는 노드 중 아래에 보이는 노드가 있는 것(영역 포함)은 맨 왼쪽에 1칸
//   '접기 칸'을 갖는다(머리줄은 접기 버튼, 본문은 그 묶음의 기간).
// - 접은 노드는 하위까지 통틀어 1칸 열 하나만 남고 계획 막대는 보이지 않는다
//   (뼈대 설계 (최신) '접힌 열'). 영역은 주차 열만, 가운데 단계·줄은 기간을
//   채우고 이름을 세로로 쌓는다.
// - 행 수 = 영역 행 + 보이는 노드가 가장 많은 경로의 행 수(접어도 그대로).
import 'node_tree.dart';

/// 머리줄 아래 본문 열의 종류
enum HeaderColKind {
  /// 보이는 하위가 있는 노드의 1칸 열(머리: 접기 버튼, 본문: 묶음 기간)
  fold,

  /// 줄: 가장 깊은 보이는 노드. 칸 수 1·3·7
  line,

  /// 접은 줄 또는 접은 가운데 단계(1칸. 그 아래 계획 전체의 기간을 채우고
  /// 이름을 세로로)
  foldedLine,

  /// 접은 영역(1칸. 주차 열만 남는다)
  foldedArea,
}

/// 본문 열 하나
class HeaderCol {
  const HeaderCol(this.kind, this.nodeId);

  final HeaderColKind kind;

  /// 이 열의 주인 노드(접기 칸·접은 열은 그 노드, 줄은 줄 노드)
  final String nodeId;

  /// 계획 막대를 그리는 열인지
  bool get drawsBars => kind == .line || kind == .fold;

  /// 칸 수(1·3·7)를 따로 정할 수 있는 열인지
  bool get hasCells => kind == .line;

  @override
  bool operator ==(Object other) =>
      other is HeaderCol && other.kind == kind && other.nodeId == nodeId;

  @override
  int get hashCode => Object.hash(kind, nodeId);
}

/// 머리줄 칸의 종류
enum HeaderBoxKind {
  /// 영역(1행. 아래 단계가 없으면 맨 아래 행까지)
  area,

  /// 보이는 중간 노드(아래에 보이는 노드가 있음)
  mid,

  /// 줄 이름
  line,

  /// 접기 버튼
  fold,
}

/// 머리줄 칸 하나: [firstCol]‥[lastCol] 열 위, [row]부터 [rowSpan]행
class HeaderBox {
  const HeaderBox({
    required this.kind,
    required this.nodeId,
    required this.title,
    required this.row,
    required this.rowSpan,
    required this.firstCol,
    required this.lastCol,
  }) : assert(rowSpan >= 1),
       assert(lastCol >= firstCol);

  final HeaderBoxKind kind;
  final String nodeId;
  final String title;
  final int row;
  final int rowSpan;
  final int firstCol;
  final int lastCol;
}

/// 영역 하나의 머리줄
class AreaHeader {
  const AreaHeader({
    required this.root,
    required this.cols,
    required this.boxes,
    required this.colOfNode,
  });

  final TreeNode root;
  final List<HeaderCol> cols;
  final List<HeaderBox> boxes;

  /// 노드 id → 그 노드의 계획이 그려지는 열 번호. 영역 안 모든 노드가 있다.
  final Map<String, int> colOfNode;
}

/// ∞ 보기 머리줄 전체
class InfiniteHeader {
  const InfiniteHeader({required this.rows, required this.areas});

  /// 머리줄 행 수(최소 [minRows], 깊은 영역은 그 단계 수만큼)
  final int rows;
  final List<AreaHeader> areas;

  /// 머리 최소 행 수(issues_1208b BC). 영역이 없거나 얕아도 3행이다.
  static const minRows = 3;

  /// 노드를 접는 키(접힘 저장·머리 고르기에 같이 쓴다). 영역은 예전과 같은
  /// 'A:<영역 이름>'을 쓴다.
  static String foldKey(TreeNode n) => n.isRoot ? 'A:${n.name}' : 'N:${n.id}';

  /// 줄 머리 키. 다시 누르면 그 줄을 1칸으로 접는다.
  static String lineKey(String nodeId) => 'L:$nodeId';

  /// 머리줄에 보이는 하위: 숨긴 하위는 건너뛰고 그 아래에서 찾는다(트리 순서).
  /// [gone]인 노드(보이는 범위 전에 만료했거나 숨김)는 하위까지 뺀다. 숨긴
  /// 노드도 숨기기 전 날을 볼 때는 보이므로 [gone]이 시점으로 가린다. [gone]이
  /// 없으면 숨긴 노드는 뺀다.
  static List<TreeNode> visibleKids(
    NodeTree t,
    String id, {
    bool Function(TreeNode n)? gone,
  }) => [
    for (final k in t.allKidsOf(id))
      if (gone?.call(k) ?? k.hidden)
        ...const <TreeNode>[]
      else if (k.inHeader)
        k
      else
        ...visibleKids(t, k.id, gone: gone),
  ];

  /// [n]부터 아래로 보이는 노드가 가장 많은 경로의 행 수
  static int _depth(NodeTree t, TreeNode n, bool Function(TreeNode)? gone) {
    var d = 0;
    for (final k in visibleKids(t, n.id, gone: gone)) {
      final kd = _depth(t, k, gone);
      if (kd > d) d = kd;
    }
    return d + 1;
  }

  /// [roots] 순서로 영역 머리줄을 만든다. [collapsed]는 접힘 키(true면 접힘).
  /// [gone]인 노드는 하위까지 빼고, 영역이 [gone]이면 그 영역을 뺀다.
  static InfiniteHeader build(
    NodeTree t,
    List<TreeNode> roots,
    Map<String, bool> collapsed, {
    bool Function(TreeNode n)? gone,
  }) {
    final live = [
      for (final r in roots)
        if (!(gone?.call(r) ?? false)) r,
    ];
    var rows = minRows;
    for (final r in live) {
      final d = _depth(t, r, gone);
      if (d > rows) rows = d;
    }
    return InfiniteHeader(
      rows: rows,
      areas: [for (final r in live) _buildArea(t, r, rows, collapsed, gone)],
    );
  }

  static AreaHeader _buildArea(
    NodeTree t,
    TreeNode root,
    int rows,
    Map<String, bool> collapsed,
    bool Function(TreeNode)? gone,
  ) {
    final cols = <HeaderCol>[];
    final boxes = <HeaderBox>[];
    final colOfNode = <String, int>{};

    void own(TreeNode n, int col) {
      colOfNode[n.id] = col;
      for (final d in t.descendants(n.id)) {
        colOfNode[d.id] = col;
      }
    }

    void place(TreeNode n, int row) {
      final kids = visibleKids(t, n.id, gone: gone);
      final first = cols.length;
      if (kids.isEmpty) {
        if (n.isRoot) {
          // 아래 단계가 없는 영역: 영역 칸이 맨 아래 행까지 세로로 병합되어
          // 그 자리를 차지한다. 이름 없는 줄 칸은 만들지 않는다(issues_1208b
          // AR). 본문 열은 줄 열 그대로라 영역의 계획 막대가 그려진다.
          cols.add(HeaderCol(.line, n.id));
          own(n, first);
          boxes.add(
            HeaderBox(
              kind: .area,
              nodeId: n.id,
              title: n.name,
              row: 0,
              rowSpan: rows,
              firstCol: first,
              lastCol: first,
            ),
          );
          return;
        }
        // 줄: 자기 행부터 맨 아래 행까지
        final folded = collapsed[lineKey(n.id)] == true;
        cols.add(HeaderCol(folded ? .foldedLine : .line, n.id));
        own(n, first);
        boxes.add(
          HeaderBox(
            kind: .line,
            nodeId: n.id,
            title: n.headerName,
            row: row,
            rowSpan: rows - row,
            firstCol: first,
            lastCol: first,
          ),
        );
        return;
      }
      final folded = collapsed[foldKey(n)] == true;
      if (folded) {
        // 접은 노드: 하위까지 통틀어 1칸 열 하나. 이름 칸은 자기 행 1칸,
        // 그 아래는 접기 버튼이라 빈 칸이 없다(issues_1208b AR).
        cols.add(HeaderCol(n.isRoot ? .foldedArea : .foldedLine, n.id));
        own(n, first);
      } else {
        // 접기 칸(이 노드 자기 계획, 숨긴 중간 노드의 계획도 여기)
        cols.add(HeaderCol(.fold, n.id));
        own(n, first);
        for (final k in kids) {
          place(k, row + 1);
        }
      }
      boxes.add(
        HeaderBox(
          kind: n.isRoot ? .area : .mid,
          nodeId: n.id,
          title: n.isRoot ? n.name : n.headerName,
          row: row,
          rowSpan: 1,
          firstCol: first,
          lastCol: cols.length - 1,
        ),
      );
      boxes.add(
        HeaderBox(
          kind: .fold,
          nodeId: n.id,
          title: '',
          row: row + 1,
          rowSpan: rows - row - 1,
          firstCol: first,
          lastCol: first,
        ),
      );
    }

    place(root, 0);
    return AreaHeader(
      root: root,
      cols: cols,
      boxes: boxes,
      colOfNode: colOfNode,
    );
  }
}
