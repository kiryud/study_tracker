import 'app_state.dart';
import 'domain_models.dart';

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
