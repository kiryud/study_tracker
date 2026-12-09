// issues_1208b AM2: 일일·주간 복습 저장 형식(v36 → v37), 시작 날, 미루기 규칙
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/periodic_review.dart';

void main() {
  test('v36 → v37: 옮길 값은 없고 새 칸은 기본값, 시작 날은 처음 읽는 날', () {
    final out = migrateAppStateJson({
      'schemaVersion': 36,
      'maxPostponements': 2,
      'reviews': <Object>[],
    });
    expect(out['schemaVersion'], AppState.schemaVersion);
    expect(out.containsKey('periodicReviewSinceDay'), isFalse);

    final st = AppState.initial().mergePersisted(out);
    expect(st.periodicReviewSinceDay, isNull);
    expect(st.reviewMarks, isEmpty);
    expect(st.weeklyReviewWeekday, AppState.defaultWeeklyReviewWeekday);
    expect(st.dailyReviewMinute, AppState.defaultReviewMinute);
    final started = st.withPeriodicReviewStart();
    expect(started.periodicReviewSinceDay, st.todayIndex);
    // 한 번 정한 시작 날은 그대로
    expect(
      started.copyWith().withPeriodicReviewStart().periodicReviewSinceDay,
      st.todayIndex,
    );
  });

  test('체크·미루기 기록은 저장했다 읽어도 같다', () {
    final st = AppState.initial().copyWith(
      periodicReviewSinceDay: 700,
      weeklyReviewWeekday: 3,
      dailyReviewMinute: 22 * 60,
      weeklyReviewMinute: 7 * 60 + 30,
      reviewMarks: const [
        PeriodicReviewMark(
          kind: ReviewKind.daily,
          day: 701,
          checked: {'a', 'b'},
          postponements: 2,
          dueDay: 704,
        ),
        PeriodicReviewMark(kind: ReviewKind.weekly, day: 700, checked: {'c'}),
      ],
    );
    final back = AppState.initial().mergePersisted(st.toPersistJson());
    expect(back.periodicReviewSinceDay, 700);
    expect(back.weeklyReviewWeekday, 3);
    expect(back.dailyReviewMinute, 22 * 60);
    expect(back.weeklyReviewMinute, 7 * 60 + 30);
    final d = back.reviewMarkOf(ReviewKind.daily, 701)!;
    expect(d.checked, {'a', 'b'});
    expect((d.postponements, d.dueDay, d.expired), (2, 704, false));
    expect(back.reviewMarkOf(ReviewKind.weekly, 700)!.checked, {'c'});
  });

  test('미루기 한 번: 횟수 +1, 제한 안이면 간격만큼 뒤로, 넘기면 만료', () {
    expect(postponeStep(postponements: 0, today: 10, max: 3, delay: 2), (
      postponements: 1,
      dueDay: 12,
      expired: false,
    ));
    expect(postponeStep(postponements: 3, today: 10, max: 3, delay: 2), (
      postponements: 4,
      dueDay: null,
      expired: true,
    ));
  });

  test('주간 복습 요일이 주에서 놓이는 날(주 시작 요일 기준)', () {
    // 날짜 번호 0 = 월요일
    final mon = AppState.initial().copyWith(
      weekStartDay: 0,
      weeklyReviewWeekday: 6,
    );
    expect(mon.weeklyReviewDayOf(7), 13);
    final sun = mon.copyWith(weekStartDay: 6, weeklyReviewWeekday: 1);
    expect(sun.weeklyReviewDayOf(6), 8);
  });
}
