// 리마인더 '오늘' 묶음: 리마인더 화면과 대시보드가 같이 쓴다(issues_1208 J-2).
import 'app_state.dart';
import 'domain_models.dart';
import 'plan_progress.dart';

extension ReminderToday on AppState {
  /// 오늘 할 루틴
  List<RoutineEntry> get todayRoutines =>
      routines.where((r) => r.isActiveOnDay(todayIndex)).toList();

  /// 오늘까지 할 복습(진행 중, 기한 순)
  List<ReviewEntry> get dueReviews =>
      reviews
          .where(
            (v) =>
                v.status == .inProgress &&
                v.dueDay != null &&
                v.dueDay! <= todayIndex,
          )
          .toList()
        ..sort((a, b) => a.dueDay!.compareTo(b.dueDay!));

  /// 오늘의 투두(대시보드, issues_1208 S-2): 기한 계획이 오늘에 걸친 것
  /// (한 것 포함), 기한이 지났는데 안 한 것, 기한 없이 안 한 것 순.
  /// 기한 없는 투두는 언제 해도 되므로 한 것은 뺀다.
  List<TodoEntry> get todayTodos {
    final dated = <TodoEntry>[], undated = <TodoEntry>[];
    for (final t in todos) {
      final plan = todoPlanOf(t.id);
      if (plan == null) {
        if (!t.done) undated.add(t);
      } else if (plan.startDay <= todayIndex &&
          (plan.endDay >= todayIndex || !t.done)) {
        dated.add(t);
      }
    }
    return [...dated, ...undated];
  }

  /// 오늘 남은 것: 안 한 루틴 + 오늘까지 할 복습 + 기한이 오늘인 안 한 투두
  int get reminderLeftToday =>
      todayRoutines.where((r) => !r.doneOn(todayIndex)).length +
      dueReviews.length +
      todos
          .where((t) => !t.done && todoPlanOf(t.id)?.endDay == todayIndex)
          .length;
}
