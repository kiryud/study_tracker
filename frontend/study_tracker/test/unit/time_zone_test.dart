// 감사 P1: 시간대는 UTC+9 고정이 아니라 기기 시간대
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import '../flutter_test_config.dart';

void main() {
  tearDown(resetTestClock);

  // 2026-12-01 00:41 UTC
  final ms = DateTime.utc(2026, 12, 1, 0, 41).millisecondsSinceEpoch;

  test('뉴욕(UTC−5): 11월 30일 19:41', () {
    AppClock.utcOffsetAt = (_) => const Duration(hours: -5);
    expect(StudyDateUtils.formatHmFromEpochMs(ms), '19:41');
    expect(StudyDateUtils.formatYmdWeekFromEpochMs(ms), '11월 30일(월)');
    expect(
      StudyDateUtils.dayIndexFromEpochMs(ms),
      StudyDateUtils.dayIndexFromIso('2026-11-30'),
    );
  });

  test('서울(UTC+9): 12월 1일 09:41, 하루 시작 04:00이면 같은 날', () {
    expect(StudyDateUtils.formatHmFromEpochMs(ms), '09:41');
    expect(
      StudyDateUtils.dayIndexFromEpochMs(ms, dayStart: '04:00'),
      StudyDateUtils.dayIndexFromIso('2026-12-01'),
    );
  });

  test('날짜·분 → 순간 → 날짜·분이 그대로(일광 절약 시간 경계 포함)', () {
    // 3월 8일 07:00 UTC부터 UTC−4, 그 전은 UTC−5
    final dst = DateTime.utc(2026, 3, 8, 7).millisecondsSinceEpoch;
    AppClock.utcOffsetAt = (t) => Duration(hours: t >= dst ? -4 : -5);
    final day = StudyDateUtils.dayIndexFromIso('2026-03-08');
    for (final m in [60, 3 * 60 + 30, 10 * 60, 23 * 60 + 59]) {
      final at = StudyDateUtils.epochMsAt(day, m);
      expect(StudyDateUtils.minuteOfDayFromEpochMs(at), m, reason: '$m');
      expect(StudyDateUtils.dayIndexFromEpochMs(at), day);
    }
  });
}
