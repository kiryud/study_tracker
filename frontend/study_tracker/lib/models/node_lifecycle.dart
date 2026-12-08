// 노드 만료·되돌리기·삭제 규칙(issues_1208 N-2·N-3). 화면·상태 코드는 이
// 파일의 함수만 쓰고 만료 판단을 따로 하지 않는다.
//
// - 자동 만료: 따르는 기간(자기 기간, 없으면 물려받은 기간)이 끝난 다음 날의
//   하루 시작 시각. 그 시각이 지났으면 그 시각으로 기록한다(앱이 꺼져 있었어도
//   소급). 기간을 다시 늘리면 풀린다.
// - 직접 만료: 누른 시각. 살아 있는 자손도 같은 시각으로 함께 만료된다.
// - 상위가 만료되면 하위는 그 시각보다 늦게 살아 있을 수 없다.
import 'node_tree.dart';

/// 만료 시각과 까닭(자동인지)
typedef Expiry = ({int at, bool auto});

/// 자동 만료를 지금 시각 [nowMs]에 맞춘 노드 목록. 바뀐 게 없으면 [t]의 목록을
/// 그대로(같은 객체) 돌려준다. [dayStartMs]는 하루 번호 → 그날 하루 시작 순간.
List<TreeNode> syncAutoExpiry(
  NodeTree t,
  int nowMs,
  int Function(int day) dayStartMs,
) {
  final changed = <String, TreeNode>{};

  void walk(TreeNode n, Expiry? parent) {
    final p = t.effectivePeriod(n.id);
    final autoAt = p == null ? null : dayStartMs(p.e + 1);
    Expiry? want;
    if (n.expiredAtMs != null && !n.expiredAuto) {
      // 직접 만료(또는 상위를 직접 만료해 함께 만료): 그대로
      want = (at: n.expiredAtMs!, auto: false);
    } else {
      if (autoAt != null && autoAt <= nowMs) want = (at: autoAt, auto: true);
      if (parent != null && (want == null || parent.at < want.at)) {
        want = parent;
      }
    }
    if (want?.at != n.expiredAtMs || (want?.auto ?? false) != n.expiredAuto) {
      changed[n.id] = n.withExpiry(want?.at, auto: want?.auto ?? false);
    }
    for (final k in t.allKidsOf(n.id)) {
      walk(k, want);
    }
  }

  for (final r in t.allKidsOf(null)) {
    walk(r, null);
  }
  if (changed.isEmpty) return t.nodes;
  return [for (final n in t.nodes) changed[n.id] ?? n];
}

/// 만료할 수 없는 까닭
enum ExpireBlock {
  missing,

  /// 이미 만료됨
  alreadyExpired,
}

/// 되돌릴 수 없는 까닭
enum RestoreBlock {
  missing,

  /// 만료되지 않음
  notExpired,

  /// 상위가 만료된 채(상위부터 되돌려야 함)
  parentExpired,

  /// 기간이 끝나 자동 만료됨(기간을 늘리면 살아남)
  periodEnded,
}

/// 직접 만료: [id]와 살아 있는 자손을 [atMs]로. 이미 만료된 자손은 그대로.
(List<TreeNode>?, ExpireBlock?) expireNode(NodeTree t, String id, int atMs) {
  final n = t.nodeOf(id);
  if (n == null) return (null, ExpireBlock.missing);
  if (n.isExpired) return (null, ExpireBlock.alreadyExpired);
  final changed = <String, TreeNode>{
    for (final x in [n, ...t.descendants(id)])
      if (!x.isExpired) x.id: x.withExpiry(atMs),
  };
  return ([for (final x in t.nodes) changed[x.id] ?? x], null);
}

/// [id]를 되돌릴 수 없는 까닭. null이면 되돌릴 수 있다.
RestoreBlock? restoreBlockOf(NodeTree t, String id) {
  final n = t.nodeOf(id);
  if (n == null) return .missing;
  if (!n.isExpired) return .notExpired;
  if (t.nodeOf(n.parentId)?.isExpired ?? false) return .parentExpired;
  if (n.expiredAuto) return .periodEnded;
  return null;
}

/// 되돌리기: [id]와, 같은 시각에 함께 직접 만료된 자손을 살린다. 그 뒤 자동
/// 만료는 [syncAutoExpiry]가 다시 맞춘다.
(List<TreeNode>?, RestoreBlock?) restoreNode(NodeTree t, String id) {
  final block = restoreBlockOf(t, id);
  if (block != null) return (null, block);
  final n = t.nodeOf(id)!;
  final at = n.expiredAtMs;
  final changed = <String, TreeNode>{
    id: n.withExpiry(null),
    for (final d in t.descendants(id))
      if (!d.expiredAuto && d.expiredAtMs == at) d.id: d.withExpiry(null),
  };
  return ([for (final x in t.nodes) changed[x.id] ?? x], null);
}

/// 지울 수 없는 까닭
enum NodeDeleteBlock {
  missing,

  /// 진행 중이거나 결과를 기다리는 측정이 그 노드(또는 하위)를 쟀음
  measuring,
}

/// 노드 삭제로 함께 지워지는 것의 개수(확인 창 문구용)
class NodeDeletionCounts {
  const NodeDeletionCounts({
    required this.descendants,
    required this.plans,
    required this.records,
  });

  /// 하위 노드 수(자기 제외)
  final int descendants;

  /// 계획(계획 막대 + 일정 블록)
  final int plans;

  /// 기록(타이머 기록 + 플래너 기록)
  final int records;
}
