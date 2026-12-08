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

  /// 오늘 남은 것: 안 한 루틴 + 오늘까지 할 복습 + 기한이 오늘인 안 한 투두
  int get reminderLeftToday =>
      todayRoutines.where((r) => !r.doneOn(todayIndex)).length +
      dueReviews.length +
      todos
          .where((t) => !t.done && todoPlanOf(t.id)?.endDay == todayIndex)
          .length;
}
