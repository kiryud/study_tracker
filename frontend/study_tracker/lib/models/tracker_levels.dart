import 'domain_models.dart';
import 'node_tree.dart';

/// 계층별 시간 한 줄: [node]와 그 자손에서 잰 구간의 합
typedef LevelTime = ({TreeNode node, int depth, double seconds});

/// [nodeId]와 그 자손에서 잰 구간의 합(초). 구간은 겹치지 않는다.
double secondsUnder(
  NodeTree tree,
  Iterable<TimerSegment> segments,
  String nodeId,
) {
  var sum = 0.0;
  for (final s in segments) {
    if (tree.isDescendant(s.nodeId, nodeId)) sum += s.seconds;
  }
  return sum;
}

/// 구간이 닿은 노드와 그 조상을 트리 순서(깊이 우선)로, 노드마다 자기와
/// 자손 구간의 합. 루트의 깊이는 0. 트리에 없는 노드의 구간은 뺀다.
List<LevelTime> levelTimes(NodeTree tree, Iterable<TimerSegment> segments) {
  final sums = <String, double>{};
  for (final s in segments) {
    for (final a in tree.ancestors(s.nodeId)) {
      sums[a.id] = (sums[a.id] ?? 0) + s.seconds;
    }
  }
  final out = <LevelTime>[];
  void walk(String? parentId, int depth) {
    for (final n in tree.allKidsOf(parentId)) {
      final sec = sums[n.id];
      if (sec == null) continue;
      out.add((node: n, depth: depth, seconds: sec));
      walk(n.id, depth + 1);
    }
  }

  walk(null, 0);
  return out;
}
