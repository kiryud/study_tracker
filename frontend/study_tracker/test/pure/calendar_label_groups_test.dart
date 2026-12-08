// issues_1208b AI: ∞ 보기 왼쪽 달력 연·월 라벨 묶음과 sticky 위치
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_label_groups.dart';

void main() {
  test('같은 열쇠가 이어지는 줄이 한 묶음, 양 끝은 범위 끝까지 늘림', () {
    // 줄 열쇠: 0 0 0 1 1 2 2 2 2 3
    const keys = [0, 0, 0, 1, 1, 2, 2, 2, 2, 3];
    final g = labelGroups((r) => keys[r], from: 2, to: 6, lo: 0, hi: 9);
    expect(g, [
      (key: 0, start: 0, count: 3),
      (key: 1, start: 3, count: 2),
      (key: 2, start: 5, count: 4),
    ]);
  });

  test('주 단위 월 묶음은 줄 첫날(주 첫 요일)이 속한 달', () {
    final jan1 = StudyDateUtils.dayIndexFromDate(DateTime.utc(2027, 1, 1));
    for (final weekStart in [0, 6]) {
      final base = StudyDateUtils.weekStartOf(jan1, weekStart);
      int rowStart(int r) => base + 7 * r;
      final g = labelGroups(
        (r) => monthKeyOfDay(rowStart(r)),
        from: 0,
        to: 2,
        lo: -10,
        hi: 10,
      );
      final jan = g.firstWhere((x) => monthOfKey(x.key) == 1);
      // 1월 묶음 첫 줄의 첫날은 1월 1일 이후 첫 주 시작 요일
      final first = rowStart(jan.start);
      expect(StudyDateUtils.dateFromDayIndex(first).month, 1);
      expect(StudyDateUtils.dateFromDayIndex(first - 7).month, 12);
    }
  });

  test('라벨은 묶음 안에서 화면 위에 붙고, 묶음 끝에서 밀려 올라간다', () {
    double top(double viewTop) => stickyLabelTop(
      groupTop: 300,
      groupHeight: 300,
      viewTop: viewTop,
      labelHeight: 50,
      pad: 6,
    );
    expect(top(0), 6, reason: '묶음이 화면 아래에 있으면 묶음 맨 위');
    expect(top(400), 106, reason: '묶음 안이면 화면 위 + 여백');
    expect(top(590), 244, reason: '묶음 끝(300 − 6 − 50)에서 멈춰 밀려 올라감');
  });

  test('묶음이 라벨보다 짧으면 아래에 붙고 위가 잘린다', () {
    final t = stickyLabelTop(
      groupTop: 0,
      groupHeight: 30,
      viewTop: 0,
      labelHeight: 50,
      pad: 6,
    );
    expect(t, 30 - 6 - 50);
  });
}
