import 'app_state.dart';
import 'domain_models.dart';
import 'node_tree.dart';

/// 목표 그래프 규칙. 관문·간선·노드는 모두 상태에서 읽는다.

/// 관문의 출처 중 채워진 수. 출처가 관문이면 그 관문이 필요한 개수를
/// 채웠는지, 노드면 끝냈는지로 센다.
int gateFulfilledCount(AppState st, SequenceGate gate, [Set<String>? seen]) {
  final visiting = {...?seen, gate.id};
  var count = 0;
  for (final srcId in gate.sources) {
    final sub = st.goalGates[srcId];
    if (sub != null) {
      if (visiting.contains(sub.id)) continue; // 순환이면 채워지지 않은 것으로
      if (gateFulfilledCount(st, sub, visiting) >= sub.requiredCount) count++;
    } else if (st.goalNodes[srcId]?.completed == true) {
      count++;
    }
  }
  return count;
}

/// 선행 간선(from → 이 노드) 중 하나라도 안 끝났으면 잠김.
bool isGoalNodeLocked(AppState st, String nodeId, int layer) {
  for (final e in st.goalEdges) {
    if (e.layer != layer || !e.isSequence || e.to != nodeId) continue;
    final gate = st.goalGates[e.from];
    final done = gate != null
        ? gateFulfilledCount(st, gate) >= gate.requiredCount
        : st.goalNodes[e.from]?.completed == true;
    if (!done) return true;
  }
  return false;
}

/// 목표 그래프 칸이 속한 영역(루트 노드 id, issues_1208 O-4). 1층 칸은
/// 가리키는 트리 노드의 루트(영역 이름을 바꿔도 따라감). 트리 노드가 없는
/// 칸은 경로 글자의 첫 칸과 이름이 같은 영역(이름을 바꾸면 끊긴다). 둘 다
/// 없으면 null.
String? goalNodeAreaId(AppState st, GoalNode n) {
  final tree = st.tree;
  if (tree.rootOf(n.nodeIdInTree) case final r?) return r.id;
  final head = n.path.split(' › ').first;
  return tree.roots.where((r) => r.name == head).firstOrNull?.id;
}

/// 목표 그래프 영역 고르기 목록: 만료되지 않은 영역(트리 순서)
List<TreeNode> goalGraphAreas(AppState st) => [
  for (final r in st.tree.roots)
    if (!r.isExpired) r,
];

/// 지금 목표 그래프에 보일 영역: 고른 영역이 살아 있으면 그것, 아니면 첫
/// 영역. 영역이 하나도 없으면 null.
TreeNode? goalGraphArea(AppState st) {
  final areas = goalGraphAreas(st);
  return areas.where((r) => r.id == st.goalGraphAreaId).firstOrNull ??
      areas.firstOrNull;
}

/// [layer]층 그래프에 보일 칸·관문·간선. 1층은 [areaId] 영역의 칸만, 관문은
/// 보이는 칸(또는 보이는 관문)에 이어진 것만, 간선은 양 끝이 다 보이는 것만.
({List<GoalNode> nodes, List<SequenceGate> gates, List<GoalEdge> edges})
goalGraphVisible(AppState st, int layer, String? areaId) {
  final nodes = [
    for (final n in st.goalNodes.values)
      if (n.layer == layer && (layer != 1 || goalNodeAreaId(st, n) == areaId))
        n,
  ];
  final shown = {for (final n in nodes) n.id};
  final layerGates = [
    for (final g in st.goalGates.values)
      if (g.layer == layer) g,
  ];
  final layerEdges = [
    for (final e in st.goalEdges)
      if (e.layer == layer) e,
  ];
  // 관문끼리 이어질 수 있어 더 늘지 않을 때까지
  final gates = <SequenceGate>[];
  var grew = true;
  while (grew) {
    grew = false;
    for (final g in layerGates) {
      if (shown.contains(g.id)) continue;
      final linked =
          g.sources.any(shown.contains) ||
          layerEdges.any(
            (e) =>
                (e.from == g.id && shown.contains(e.to)) ||
                (e.to == g.id && shown.contains(e.from)),
          );
      if (linked) {
        shown.add(g.id);
        gates.add(g);
        grew = true;
      }
    }
  }
  final edges = [
    for (final e in layerEdges)
      if (shown.contains(e.from) && shown.contains(e.to)) e,
  ];
  return (nodes: nodes, gates: gates, edges: edges);
}
