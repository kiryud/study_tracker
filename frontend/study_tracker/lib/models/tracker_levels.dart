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
/// 자손 구간이 덮는 시간(초). 겹치는 시간은 한 번만 센다(합집합,
/// issues_1208 AA 규칙). 루트의 깊이는 0. 트리에 없는 노드의 구간은 뺀다.
List<LevelTime> levelTimes(NodeTree tree, Iterable<TimerSegment> segments) {
  final spans = <String, List<TimerSegment>>{};
  for (final s in segments) {
    for (final a in tree.ancestors(s.nodeId)) {
      spans.putIfAbsent(a.id, () => []).add(s);
    }
  }
  final out = <LevelTime>[];
  void walk(String? parentId, int depth) {
    for (final n in tree.allKidsOf(parentId)) {
      final segs = spans[n.id];
      if (segs == null) continue;
      out.add((node: n, depth: depth, seconds: coveredSeconds(segs)));
      walk(n.id, depth + 1);
    }
  }

  walk(null, 0);
  return out;
}

/// 구간들이 덮는 시간(초). 겹치는 시간은 한 번만 센다.
double coveredSeconds(Iterable<TimerSegment> segments) {
  final sorted = [
    for (final s in segments)
      if (s.endMs > s.startMs) s,
  ]..sort((a, b) => a.startMs.compareTo(b.startMs));
  var total = 0;
  int? from, to;
  for (final s in sorted) {
    if (to != null && s.startMs <= to) {
      if (s.endMs > to) to = s.endMs;
      continue;
    }
    if (from != null) total += to! - from;
    from = s.startMs;
    to = s.endMs;
  }
  if (from != null) total += to! - from;
  return total / 1000;
}
