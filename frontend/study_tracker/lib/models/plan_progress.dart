// 계획(PlanBar)의 진행과 투두-계획 연결. 진행은 저장하지 않고 여기서만 계산한다.
import 'app_state.dart';
import 'domain_models.dart';

/// 상태 하나당 한 번 만드는 '계획 id → 이은 기록의 양 합'
final _linkedCache = Expando<Map<String, int>>('계획에 이은 기록 양');

/// 한 일 기록 하나의 양: 양 칸의 첫 숫자, 없으면 1
int recordAmountOf(PlannerRecord r) {
  final m = RegExp(r'\d+').firstMatch(r.amountText ?? '');
  return m == null ? 1 : int.parse(m.group(0)!);
}

extension PlanProgress on AppState {
  /// 계획마다 이은 한 일의 양: 플래너 한 일 기록(양) + 등록한 트래커 측정
  /// (한 번 측정에 1, 플래너 한 일과 1:1)
  Map<String, int> get _linkedDone => _linkedCache[this] ??= () {
    final out = <String, int>{};
    for (final r in plannerRecords) {
      final id = r.barId;
      if (id != null) out[id] = (out[id] ?? 0) + recordAmountOf(r);
    }
    final sessions = <String, Set<String>>{};
    for (final l in trackerLogs) {
      final id = l.barId;
      if (id != null && l.registered) {
        (sessions[id] ??= {}).add(l.sessionId);
      }
    }
    for (final e in sessions.entries) {
      out[e.key] = (out[e.key] ?? 0) + e.value.length;
    }
    return out;
  }();

  /// 투두 [todoId]의 계획(기한을 정했을 때만 있음)
  PlanBar? todoPlanOf(String todoId) =>
      bars.where((b) => b.todoId == todoId).firstOrNull;

  /// 계획 [b]의 한 양 = 직접 넣은 양(PlanBar.done) + 이은 한 일의 양.
  /// 투두 계획은 그 투두를 했으면 1.
  int doneOf(PlanBar b) {
    final todoId = b.todoId;
    if (todoId != null) {
      final t = todos.where((t) => t.id == todoId).firstOrNull;
      return t != null && t.done ? 1 : 0;
    }
    return b.done + (_linkedDone[b.id] ?? 0);
  }

  /// 0~1 진행 비율. 목표 양이 없으면 0.
  double progressOf(PlanBar b) =>
      b.total > 0 ? (doneOf(b) / b.total).clamp(0.0, 1.0) : 0.0;
}
