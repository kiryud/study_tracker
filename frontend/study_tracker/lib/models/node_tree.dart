import 'dart:math' as math;
import '../core/utils/new_id.dart' as ids;

/// 1층 노드 트리 (ver.1.0.1 목업 2026-12-03 `TREE`).
///
/// 영역이 루트 노드이고 그 아래로 깊이 제한 없이 노드가 이어진다
/// (영역 › 학년도 › 과목 › 세부). 줄(LaneTarget)은 같은 id의 노드를 가리킨다.
///
/// 기간: 노드는 자기 기간을 가질 수 있다. 없으면 가장 가까운 상위의 기간을
/// 물려받고, 상위 어디에도 없으면 무기한이다(목업 perOwn / perOf).

/// 기간 [s, e] (하루 번호, 양끝 포함)
typedef NodePeriod = ({int s, int e});

/// 물려받은 기간: 어느 노드([by])의 기간인지까지
typedef InheritedPeriod = ({int s, int e, String by});

/// 노드에 직접 정한 포모도로 집중·휴식 시간(분). 노드에 없으면 가장 가까운
/// 부모의 값, 그래도 없으면 설정 기본값을 쓴다(TimerService.resolveFocusBreak).
class NodeTimer {
  const NodeTimer({required this.focusMin, required this.breakMin})
    : assert(focusMin > 0 && breakMin > 0, '집중·휴식 시간은 1분 이상');

  final int focusMin;
  final int breakMin;

  Map<String, dynamic> toJson() => {'focusMin': focusMin, 'breakMin': breakMin};

  factory NodeTimer.fromJson(Map<String, dynamic> j) =>
      NodeTimer(focusMin: j['focusMin'] as int, breakMin: j['breakMin'] as int);

  @override
  bool operator ==(Object other) =>
      other is NodeTimer &&
      other.focusMin == focusMin &&
      other.breakMin == breakMin;

  @override
  int get hashCode => Object.hash(focusMin, breakMin);
}

class TreeNode {
  const TreeNode({
    required this.id,
    required this.parentId,
    required this.name,
    required this.createdAtMs,
    this.createdAtEstimated = false,
    this.expiredAtMs,
    this.expiredAuto = false,
    this.startDay,
    this.endDay,
    this.order = 0,
    this.hiddenAtMs,
    this.colorHex,
    this.timer,
    this.shortName,
    this.inHeader = false,
  }) : assert(
         (startDay == null) == (endDay == null),
         '기간은 시작·끝이 둘 다 있거나 둘 다 없어야 한다',
       ),
       assert(!expiredAuto || expiredAtMs != null, '자동 만료는 만료 시각이 있어야 한다');

  /// 영역 루트는 'A:<이름>' (목업과 같음)
  final String id;

  /// 루트면 null
  final String? parentId;
  final String name;

  /// 노드를 만든 실제 시각(AppClock, epoch ms). 기간(계획)과 따로인 이력.
  final int createdAtMs;

  /// [createdAtMs]가 마이그레이션에서 추정한 값인지(issues_1208 N-1)
  final bool createdAtEstimated;

  /// 만료한 실제 시각. null이면 살아 있다. 숨김([hidden])과 다른 뜻이다.
  final int? expiredAtMs;

  /// 기간이 끝나 자동으로 만료됐는지(기간을 늘리면 풀린다). false면 직접
  /// 만료했거나 상위를 직접 만료해 함께 만료된 것.
  final bool expiredAuto;

  bool get isExpired => expiredAtMs != null;

  /// [ms] 순간에 이미 만료됐는가
  bool expiredBy(int ms) => expiredAtMs != null && ms >= expiredAtMs!;

  final int? startDay;
  final int? endDay;

  /// 같은 부모 안의 순서. 루트끼리의 순서는 영역 우선순위.
  final int order;

  /// 숨긴 실제 시각. null이면 숨기지 않았다. 숨긴 노드와 그 하위는 고르기
  /// 목록에서 빠지고, 보기에서는 숨긴 뒤의 날부터 빠진다(그 전 날을 볼 때는
  /// 보인다). 만료와 달리 끝났다는 뜻이 아니다.
  final int? hiddenAtMs;

  bool get hidden => hiddenAtMs != null;

  /// 색(#RRGGBB). 영역 루트에 둔다. 없으면 기본 색.
  final String? colorHex;

  /// 직접 고친 타이머 시간. null이면 부모 값을 따른다.
  final NodeTimer? timer;

  /// ∞ 보기 머리줄에 쓰는 줄인 이름(예: '28학년도'). 없으면 [name].
  final String? shortName;

  /// ∞ 보기 머리줄에 보이기(영역 아래 노드만 뜻이 있다. 영역은 늘 1행).
  final bool inHeader;

  /// 머리줄에 쓰는 이름
  String get headerName => shortName ?? name;

  bool get isRoot => parentId == null;

  /// 자기 기간 (없으면 null)
  NodePeriod? get ownPeriod =>
      startDay == null ? null : (s: startDay!, e: endDay!);

  static String rootIdOf(String areaName) => 'A:$areaName';

  TreeNode copyWith({
    String? parentId,
    String? name,
    int? order,
    NodeTimer? timer,
    bool clearTimer = false,
    String? shortName,
    bool clearShortName = false,
    bool? inHeader,
  }) => TreeNode(
    id: id,
    parentId: parentId ?? this.parentId,
    name: name ?? this.name,
    createdAtMs: createdAtMs,
    createdAtEstimated: createdAtEstimated,
    expiredAtMs: expiredAtMs,
    expiredAuto: expiredAuto,
    startDay: startDay,
    endDay: endDay,
    order: order ?? this.order,
    hiddenAtMs: hiddenAtMs,
    colorHex: colorHex,
    timer: clearTimer ? null : (timer ?? this.timer),
    shortName: clearShortName ? null : (shortName ?? this.shortName),
    inHeader: inHeader ?? this.inHeader,
  );

  /// 자기 기간 바꾸기. null이면 지움(상위를 따르거나 무기한).
  TreeNode withPeriod(NodePeriod? p) => TreeNode(
    id: id,
    parentId: parentId,
    name: name,
    createdAtMs: createdAtMs,
    createdAtEstimated: createdAtEstimated,
    expiredAtMs: expiredAtMs,
    expiredAuto: expiredAuto,
    startDay: p?.s,
    endDay: p?.e,
    order: order,
    hiddenAtMs: hiddenAtMs,
    colorHex: colorHex,
    timer: timer,
    shortName: shortName,
    inHeader: inHeader,
  );

  /// 만료 바꾸기. [at]이 null이면 되돌리기(살림).
  TreeNode withExpiry(int? at, {bool auto = false}) => TreeNode(
    id: id,
    parentId: parentId,
    name: name,
    createdAtMs: createdAtMs,
    createdAtEstimated: createdAtEstimated,
    expiredAtMs: at,
    expiredAuto: at != null && auto,
    startDay: startDay,
    endDay: endDay,
    order: order,
    hiddenAtMs: hiddenAtMs,
    colorHex: colorHex,
    timer: timer,
    shortName: shortName,
    inHeader: inHeader,
  );

  /// 숨기기·숨김 풀기. [at]이 null이면 푼다.
  TreeNode withHidden(int? at) => TreeNode(
    id: id,
    parentId: parentId,
    name: name,
    createdAtMs: createdAtMs,
    createdAtEstimated: createdAtEstimated,
    expiredAtMs: expiredAtMs,
    expiredAuto: expiredAuto,
    startDay: startDay,
    endDay: endDay,
    order: order,
    hiddenAtMs: at,
    colorHex: colorHex,
    timer: timer,
    shortName: shortName,
    inHeader: inHeader,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'parentId': parentId,
    'name': name,
    'createdAtMs': createdAtMs,
    if (createdAtEstimated) 'createdAtEstimated': true,
    if (expiredAtMs != null) 'expiredAtMs': expiredAtMs,
    if (expiredAuto) 'expiredAuto': true,
    if (startDay != null) 'startDay': startDay,
    if (endDay != null) 'endDay': endDay,
    'order': order,
    if (hiddenAtMs != null) 'hiddenAtMs': hiddenAtMs,
    if (colorHex != null) 'colorHex': colorHex,
    if (timer != null) 'timer': timer!.toJson(),
    if (shortName != null) 'shortName': shortName,
    if (inHeader) 'inHeader': true,
  };

  factory TreeNode.fromJson(Map<String, dynamic> j) => TreeNode(
    id: j['id'] as String,
    parentId: j['parentId'] as String?,
    name: j['name'] as String,
    createdAtMs: j['createdAtMs'] as int,
    createdAtEstimated: (j['createdAtEstimated'] as bool?) ?? false,
    expiredAtMs: j['expiredAtMs'] as int?,
    expiredAuto: (j['expiredAuto'] as bool?) ?? false,
    startDay: j['startDay'] as int?,
    endDay: j['endDay'] as int?,
    order: (j['order'] as int?) ?? 0,
    hiddenAtMs: j['hiddenAtMs'] as int?,
    colorHex: j['colorHex'] as String?,
    timer: j['timer'] is Map
        ? NodeTimer.fromJson(Map<String, dynamic>.from(j['timer'] as Map))
        : null,
    shortName: j['shortName'] as String?,
    inHeader: (j['inHeader'] as bool?) ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is TreeNode &&
      other.id == id &&
      other.parentId == parentId &&
      other.name == name &&
      other.createdAtMs == createdAtMs &&
      other.createdAtEstimated == createdAtEstimated &&
      other.expiredAtMs == expiredAtMs &&
      other.expiredAuto == expiredAuto &&
      other.startDay == startDay &&
      other.endDay == endDay &&
      other.order == order &&
      other.hiddenAtMs == hiddenAtMs &&
      other.colorHex == colorHex &&
      other.timer == timer &&
      other.shortName == shortName &&
      other.inHeader == inHeader;

  @override
  int get hashCode => Object.hash(
    id,
    parentId,
    name,
    createdAtMs,
    createdAtEstimated,
    expiredAtMs,
    expiredAuto,
    startDay,
    endDay,
    order,
    hiddenAtMs,
    colorHex,
    timer,
    shortName,
    inHeader,
  );

  @override
  String toString() =>
      'TreeNode($id ← $parentId "$name"'
      '${startDay == null ? '' : ' $startDay~$endDay'})';
}

/// 기간을 바꾸려 할 때의 결과
sealed class PeriodChange {
  const PeriodChange();
}

/// 그대로 적용됨
class PeriodApplied extends PeriodChange {
  const PeriodApplied(this.nodes);
  final List<TreeNode> nodes;
}

/// 상위 기간을 넘어서 물어봐야 함(목업: 상위까지 늘리기 / 안으로 맞추기 / 취소)
class PeriodExceedsParent extends PeriodChange {
  const PeriodExceedsParent({required this.wanted, required this.parent});
  final NodePeriod wanted;
  final InheritedPeriod parent;
}

/// 노드 옮기기(부모 바꾸기) 결과
sealed class NodeMove {
  const NodeMove();
}

/// 옮겨짐
class NodeMoved extends NodeMove {
  const NodeMoved(this.nodes);
  final List<TreeNode> nodes;
}

/// 옮길 수 없는 까닭
enum NodeMoveBlock {
  /// 영역(루트)은 부모 아래로 옮기지 않는다. 영역 순서는 끌어서 바꾼다.
  isArea,

  /// 자기 자신이나 자기 하위 아래로
  intoItself,

  /// 이미 그 부모 아래
  sameParent,

  /// 옮길 노드나 새 부모가 없음
  missing,

  /// 노드(또는 하위)의 기간이 새 부모가 따르는 기간 밖
  outsideParentPeriod,
}

class NodeMoveBlocked extends NodeMove {
  const NodeMoveBlocked(this.reason);
  final NodeMoveBlock reason;
}

/// 트리 조회·기간 계산. 노드 목록에서 만들고 바꾸지 않는다.
class NodeTree {
  NodeTree(this.nodes)
    : _byId = {for (final n in nodes) n.id: n},
      _kids = _groupKids(nodes);

  final List<TreeNode> nodes;
  final Map<String, TreeNode> _byId;
  final Map<String?, List<TreeNode>> _kids;

  static Map<String?, List<TreeNode>> _groupKids(List<TreeNode> nodes) {
    final out = <String?, List<TreeNode>>{};
    for (final n in nodes) {
      out.putIfAbsent(n.parentId, () => []).add(n);
    }
    for (final list in out.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }
    return out;
  }

  TreeNode? nodeOf(String? id) => id == null ? null : _byId[id];

  bool contains(String? id) => id != null && _byId.containsKey(id);

  /// 숨기지 않은 하위(순서대로). [parentId]가 null이면 영역 루트들.
  List<TreeNode> kidsOf(String? parentId) => [
    for (final n in _kids[parentId] ?? const <TreeNode>[])
      if (!n.hidden) n,
  ];

  /// 숨긴 것까지 포함한 하위(순서대로)
  List<TreeNode> allKidsOf(String? parentId) =>
      List.unmodifiable(_kids[parentId] ?? const <TreeNode>[]);

  List<TreeNode> get roots => kidsOf(null);

  /// [parentId] 아래 하위의 순서를 [ids] 순서로 바꾼 노드 목록([ids]에 없는
  /// 하위는 원래 순서대로 뒤에)
  List<TreeNode> withKidsOrder(String? parentId, List<String> ids) {
    final kids = allKidsOf(parentId);
    int rank(TreeNode n) {
      final i = ids.indexOf(n.id);
      return i < 0 ? ids.length + kids.indexOf(n) : i;
    }

    final orderOf = {for (final k in kids) k.id: rank(k)};
    return [
      for (final n in nodes)
        orderOf.containsKey(n.id) ? n.copyWith(order: orderOf[n.id]) : n,
    ];
  }

  /// [id] 노드가 숨겨진 시각: 자기와 상위의 숨긴 시각 중 가장 이른 것.
  /// 어느 것도 숨기지 않았으면 null.
  int? hiddenAtOf(String? id) {
    int? at;
    for (final n in ancestors(id)) {
      final h = n.hiddenAtMs;
      if (h != null && (at == null || h < at)) at = h;
    }
    return at;
  }

  /// 루트부터 [id]까지 (자기 포함)
  List<TreeNode> ancestors(String? id) {
    final out = <TreeNode>[];
    final seen = <String>{};
    var n = nodeOf(id);
    while (n != null && seen.add(n.id)) {
      out.insert(0, n);
      n = nodeOf(n.parentId);
    }
    return out;
  }

  /// "수능 › 28학년도 수능 › 국어 › 독서·문학". [from]을 주면 그 아래부터.
  String pathOf(String? id, {String? from}) {
    final a = ancestors(id);
    final k = from == null ? 0 : a.indexWhere((n) => n.id == from) + 1;
    return a.skip(k).map((n) => n.name).join(' › ');
  }

  TreeNode? rootOf(String? id) {
    final a = ancestors(id);
    return a.isEmpty ? null : a.first;
  }

  /// [id]가 [ancestor]이거나 그 아래인가
  bool isDescendant(String? id, String? ancestor) =>
      ancestor != null && ancestors(id).any((n) => n.id == ancestor);

  /// [id] 아래 모든 노드(자기 제외, 숨긴 것 포함). 부모가 고리를 이룬
  /// 저장본에서도 끝나도록 한 번 들른 노드는 다시 들르지 않는다.
  List<TreeNode> descendants(String id) {
    final out = <TreeNode>[];
    final seen = <String>{id};
    void walk(String pid) {
      for (final k in allKidsOf(pid)) {
        if (!seen.add(k.id)) continue;
        out.add(k);
        walk(k.id);
      }
    }

    walk(id);
    return out;
  }

  /// 영역 루트 노드 (이름으로)
  TreeNode? rootNamed(String areaName) {
    for (final r in allKidsOf(null)) {
      if (r.name == areaName) return r;
    }
    return null;
  }

  // ── 기간 ──

  NodePeriod? ownPeriod(String id) => nodeOf(id)?.ownPeriod;

  /// 자기 기간, 없으면 가장 가까운 상위의 기간. 어디에도 없으면 null(무기한).
  InheritedPeriod? effectivePeriod(String? id) {
    final a = ancestors(id);
    for (var k = a.length - 1; k >= 0; k--) {
      final p = a[k].ownPeriod;
      if (p != null) return (s: p.s, e: p.e, by: a[k].id);
    }
    return null;
  }

  /// 바로 위 노드가 따르는 기간
  InheritedPeriod? parentPeriod(String id) {
    final n = nodeOf(id);
    return n?.parentId == null ? null : effectivePeriod(n!.parentId);
  }

  /// 자기 기간이 이 노드의 자기 기간 밖으로 나간 하위 노드들 (경고용)
  List<TreeNode> descendantsOutside(String id) {
    final own = ownPeriod(id);
    if (own == null) return const [];
    return [
      for (final d in descendants(id))
        if (d.ownPeriod case final p? when p.s < own.s || p.e > own.e) d,
    ];
  }

  /// 영역 기간 구간: 루트에 기간이 있으면 그 하나, 없으면 기간 있는 자식들
  /// (시작 순). ∞ 보기 열 이어붙이기에서 쓴다.
  List<({int s, int e, String id})> areaSegments(String areaName) {
    final r = rootNamed(areaName);
    if (r == null) return const [];
    if (r.ownPeriod case final p?) return [(s: p.s, e: p.e, id: r.id)];
    return [
      for (final k in kidsOf(r.id))
        if (k.ownPeriod case final p?) (s: p.s, e: p.e, id: k.id),
    ]..sort((a, b) => a.s.compareTo(b.s));
  }

  // ── 구조 바꾸기 ──

  /// [parentId] 아래 하위(숨기지 않은 것) 중 [oldIndex]를 [newIndex] 자리로
  /// (ReorderableListView 규칙: 뒤로 옮기면 [newIndex]는 빼기 전 기준).
  List<TreeNode> reorderKids(String? parentId, int oldIndex, int newIndex) {
    final ids = [for (final k in kidsOf(parentId)) k.id];
    if (oldIndex < 0 || oldIndex >= ids.length) return nodes;
    final to = (newIndex > oldIndex ? newIndex - 1 : newIndex).clamp(
      0,
      ids.length - 1,
    );
    ids.insert(to, ids.removeAt(oldIndex));
    return withKidsOrder(parentId, ids);
  }

  /// [id]를 [newParentId] 아래 맨 끝으로 옮긴다(재분류: 기록은 노드 id를
  /// 가리키므로 지난 기록도 새 경로로 보인다).
  NodeMove moveUnder(String id, String newParentId) {
    final n = nodeOf(id);
    if (n == null || !contains(newParentId)) {
      return const NodeMoveBlocked(.missing);
    }
    if (n.isRoot) return const NodeMoveBlocked(.isArea);
    if (isDescendant(newParentId, id)) {
      return const NodeMoveBlocked(.intoItself);
    }
    if (n.parentId == newParentId) return const NodeMoveBlocked(.sameParent);
    final pp = effectivePeriod(newParentId);
    if (pp != null) {
      for (final x in [n, ...descendants(id)]) {
        if (x.ownPeriod case final p? when p.s < pp.s || p.e > pp.e) {
          return const NodeMoveBlocked(.outsideParentPeriod);
        }
      }
    }
    final order =
        allKidsOf(newParentId).fold(-1, (m, k) => math.max(m, k.order)) + 1;
    return NodeMoved(
      _replace({id: n.copyWith(parentId: newParentId, order: order)}),
    );
  }

  // ── 기간 바꾸기 (목업 PeriodBox의 apply / widen / clamp) ──

  List<TreeNode> _replace(Map<String, TreeNode> changed) => [
    for (final n in nodes) changed[n.id] ?? n,
  ];

  /// 자기 기간을 [wanted]로 (null이면 지움). 상위 기간을 넘으면 묻는다.
  PeriodChange setPeriod(String id, NodePeriod? wanted) {
    final n = nodeOf(id);
    if (n == null) return PeriodApplied(nodes);
    final pp = parentPeriod(id);
    if (wanted != null && pp != null && (wanted.s < pp.s || wanted.e > pp.e)) {
      return PeriodExceedsParent(wanted: wanted, parent: pp);
    }
    return PeriodApplied(_replace({id: n.withPeriod(wanted)}));
  }

  /// 상위까지 늘리기: 자기 기간이 있는 상위를 모두 [wanted]를 덮도록 넓히고
  /// 이 노드에 [wanted]를 넣는다.
  List<TreeNode> widenAncestors(String id, NodePeriod wanted) {
    final changed = <String, TreeNode>{};
    final a = ancestors(id);
    for (final anc in a.take(math.max(0, a.length - 1))) {
      final p = anc.ownPeriod;
      if (p == null) continue;
      changed[anc.id] = anc.withPeriod((
        s: math.min(p.s, wanted.s),
        e: math.max(p.e, wanted.e),
      ));
    }
    final n = nodeOf(id);
    if (n != null) changed[id] = n.withPeriod(wanted);
    return _replace(changed);
  }

  /// 상위 기간 안으로 맞추기. 양끝을 상위 안으로 넣고, 끝이 시작보다 앞이
  /// 되면 시작에 맞춘다.
  List<TreeNode> clampToParent(String id, NodePeriod wanted) {
    final n = nodeOf(id);
    final pp = parentPeriod(id);
    if (n == null) return nodes;
    if (pp == null) return _replace({id: n.withPeriod(wanted)});
    // 목업은 시작을 max, 끝을 min으로만 자르는데, 고른 기간이 통째로 밖이면
    // 결과가 상위 밖에 남는다. 양끝을 모두 상위 안으로 넣는다.
    final s = wanted.s.clamp(pp.s, pp.e);
    var e = wanted.e.clamp(pp.s, pp.e);
    if (e < s) e = s;
    return _replace({id: n.withPeriod((s: s, e: e))});
  }

  // ── 노드 만들기 ──

  /// [names] 경로(첫 칸은 영역)를 따라 노드를 찾거나 만든다. 마지막 노드의
  /// id는 [leafId](없으면 새로 만든 id). 반환: (새 노드 목록, 마지막 노드 id)
  (List<TreeNode>, String) ensurePath(
    List<String> names, {
    required int nowMs,
    String? leafId,
    String Function(String? parentId, String name)? newId,
  }) {
    assert(names.isNotEmpty);
    final out = [...nodes];
    final byId = {for (final n in out) n.id: n};
    String makeId(String? pid, String name) =>
        newId?.call(pid, name) ?? ids.newId('nd');
    int nextOrder(String? pid) =>
        out
            .where((n) => n.parentId == pid)
            .fold(-1, (m, n) => math.max(m, n.order)) +
        1;

    String? parent;
    for (var k = 0; k < names.length; k++) {
      final name = names[k];
      final last = k == names.length - 1;
      if (k == 0) {
        final rid = TreeNode.rootIdOf(name);
        if (!byId.containsKey(rid)) {
          final r = TreeNode(
            id: rid,
            parentId: null,
            name: name,
            createdAtMs: nowMs,
            order: nextOrder(null),
          );
          out.add(r);
          byId[rid] = r;
        }
        // 영역 자체가 마지막이면 루트를 그대로 쓴다
        parent = rid;
        continue;
      }
      if (last && leafId != null) {
        if (!byId.containsKey(leafId)) {
          final n = TreeNode(
            id: leafId,
            parentId: parent,
            name: name,
            createdAtMs: nowMs,
            order: nextOrder(parent),
          );
          out.add(n);
          byId[leafId] = n;
        }
        parent = leafId;
        continue;
      }
      final found = out.where((n) => n.parentId == parent && n.name == name);
      if (found.isNotEmpty) {
        parent = found.first.id;
        continue;
      }
      final id = makeId(parent, name);
      final n = TreeNode(
        id: id,
        parentId: parent,
        name: name,
        createdAtMs: nowMs,
        order: nextOrder(parent),
      );
      out.add(n);
      byId[id] = n;
      parent = id;
    }
    return (out, parent!);
  }
}
