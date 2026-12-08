// issues_1208 H-2: 하루 = 하루 시작 시각부터 다음 날 같은 시각까지
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/day_window.dart';

void main() {
  const day = 700;
  final w = DayWindow(day, 4 * 60);

  test('시계 분 구간 길이: 끝이 이르면 자정을 넘긴 것', () {
    expect(StudyDateUtils.clockSpanMinutes(60, 120), 60);
    expect(StudyDateUtils.clockSpanMinutes(23 * 60, 60), 120);
    expect(StudyDateUtils.clockSpanMinutes(23 * 60, 24 * 60), 60);
    expect(StudyDateUtils.clockSpanMinutes(300, 300), 0);
  });

  test('하루 시작 04:00: 04시가 맨 위, 자정 뒤 01시는 아래쪽', () {
    expect(w.offsetOfClock(4 * 60), 0);
    expect(w.offsetOfClock(9 * 60), 5 * 60);
    expect(w.offsetOfClock(60), 21 * 60);
    expect(w.clockOfOffset(21 * 60), 60);
    expect(w.clockOfOffset(24 * 60), 4 * 60, reason: '창 끝은 다음 하루 시작');
    expect(w.spanOfClock(60, 120), (s: 21 * 60, e: 22 * 60));
    expect(w.spanOfClock(23 * 60, 60), (
      s: 19 * 60,
      e: 21 * 60,
    ), reason: '자정을 넘긴 구간');
    expect(w.spanOfClock(3 * 60, 5 * 60), (
      s: 23 * 60,
      e: 24 * 60,
    ), reason: '창 끝에서 자름');
  });

  test('글자: 하루 시작 00:00이면 창 끝은 24:00, 04:00이면 04:00', () {
    expect(DayWindow(day, 0).formatOffset(24 * 60), '24:00');
    expect(DayWindow(day, 0).formatOffset(23 * 60), '23:00');
    expect(w.formatOffset(24 * 60), '04:00');
    expect(w.formatOffset(21 * 60), '01:00');
  });

  test('순간 구간: 창은 그날 04:00 ~ 다음 날 04:00', () {
    expect(w.fromMs, StudyDateUtils.epochMsAt(day, 4 * 60));
    expect(w.toMs, StudyDateUtils.epochMsAt(day + 1, 4 * 60));
    final a = StudyDateUtils.epochMsAt(day + 1, 60);
    final b = StudyDateUtils.epochMsAt(day + 1, 5 * 60);
    expect(w.spanOfEpoch(a, b), (s: 21 * 60, e: 24 * 60));
    expect(DayWindow(day + 1, 4 * 60).spanOfEpoch(a, b), (s: 0, e: 60));
    expect(w.spanOfEpoch(w.toMs, w.toMs + 1000), isNull);
    expect(w.offsetOfEpoch(a), 21 * 60);
    expect(w.epochAt(21 * 60), a);
  });

  test('순간이 든 창과 dayIndexFromEpochMs(하루 시작)가 같은 날', () {
    for (final m in [0, 59, 4 * 60 - 1, 4 * 60, 12 * 60, 23 * 60 + 59]) {
      final ms = StudyDateUtils.epochMsAt(day + 1, m);
      final d = StudyDateUtils.dayIndexFromEpochMs(ms, dayStart: '04:00');
      expect(DayWindow(d, 4 * 60).offsetOfEpoch(ms), isNotNull, reason: '$m');
    }
  });
}
