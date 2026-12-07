// 계획(PlanBar)의 진행과 투두-계획 연결. 진행은 저장하지 않고 여기서만 계산한다.
import 'app_state.dart';
import 'domain_models.dart';

extension PlanProgress on AppState {
  /// 투두 [todoId]의 계획(기한을 정했을 때만 있음)
  PlanBar? todoPlanOf(String todoId) =>
      bars.where((b) => b.todoId == todoId).firstOrNull;

  /// 계획 [b]의 한 양. 투두 계획은 그 투두를 했으면 1.
  int doneOf(PlanBar b) {
    final todoId = b.todoId;
    if (todoId != null) {
      final t = todos.where((t) => t.id == todoId).firstOrNull;
      return t != null && t.done ? 1 : 0;
    }
    return b.done;
  }

  /// 0~1 진행 비율. 목표 양이 없으면 0.
  double progressOf(PlanBar b) =>
      b.total > 0 ? (doneOf(b) / b.total).clamp(0.0, 1.0) : 0.0;
}
