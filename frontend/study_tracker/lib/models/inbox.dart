// 알림함: 지금 처리할 일이 남은 것만. 따로 저장하지 않고 앱 상태에서 계산하므로
// 리마인더·플래너 어디서 처리해도 똑같이 사라진다.
import 'app_state.dart';
import 'domain_models.dart';
import 'periodic_review.dart';

extension AppStateInbox on AppState {
  /// 처리할 것: 열린 확인 항목. 사유 필요 먼저, 그다음 확인 필요, 각각 날짜 순.
  /// 끄는 스위치가 없다.
  List<PlanCheckItem> get openChecksSorted =>
      checks.where((x) => x.isOpen).toList()..sort((a, b) {
        final pri =
            (a.status == .needReason ? 0 : 1) -
            (b.status == .needReason ? 0 : 1);
        return pri != 0 ? pri : a.day.compareTo(b.day);
      });

  /// 복습: 진행 중이고 오늘이 기한이거나 지난 것(지난 것 먼저). '복습 알림'을 끄면 없음.
  List<ReviewEntry> get inboxReviews => !pushReviewEnabled
      ? const []
      : (reviews
            .where(
              (v) =>
                  v.status == .inProgress &&
                  v.dueDay != null &&
                  v.dueDay! <= todayIndex,
            )
            .toList()
          ..sort((a, b) => a.dueDay!.compareTo(b.dueDay!)));

  /// 일일·주간 복습(issues_1208b AM2): 놓친 일일 복습, 오늘 것은 정한 알림
  /// 시각부터. 주간은 정한 요일의 알림 시각부터 그 주 끝까지. '복습 알림'을
  /// 끄면 없음.
  List<PeriodicReview> get inboxPeriodicReviews => !pushReviewEnabled
      ? const []
      : [...alarmedDailyReviews, ?alarmedWeeklyReview];

  /// 루틴: 오늘 해당하고 아직 안 한 것(수량 루틴은 목표에 닿으면 했음이 된다).
  /// '루틴 알림'을 끄면 없음.
  List<RoutineEntry> get inboxRoutines => !pushRoutineEnabled
      ? const []
      : routines
            .where((r) => r.isActiveOnDay(todayIndex) && !r.doneOn(todayIndex))
            .toList();

  /// 알림함 전체 개수(앱 바 배지)
  int get inboxCount =>
      openChecksSorted.length +
      inboxReviews.length +
      inboxPeriodicReviews.length +
      inboxRoutines.length;
}

/// 배지 숫자: 100 이상은 99+
String badgeText(int n) => n > 99 ? '99+' : '$n';
