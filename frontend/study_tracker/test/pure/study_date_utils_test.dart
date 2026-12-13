// 기능: 날짜 인덱스·하루 시작 경계 계산
// 근거: 근거 못 찾음
// 옮기기 전: test/pure/timer_and_date_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

void main() {
  group('StudyDateUtils (ver.1.0.1)', () {
    test('2026-12-01 기준 인덱스 701 및 요일 계산 검증', () {
      final idx = StudyDateUtils.dayIndexFromIso('2026-12-01');
      expect(idx, 701);
      expect(StudyDateUtils.weekdayOf(idx), '화');
      expect(StudyDateUtils.formatMonthDayWeek(idx), '12월 1일(화)');
      expect(StudyDateUtils.isoFromDayIndex(idx), '2026-12-01');
    });

    test('하루 시작 시각(04:00) 경계에 따른 날짜 분리 검증', () {
      // 2026-12-01 02:30 KST -> 04:00 시작 기준 전날(11/30)로 산정
      final earlyDec1Ms = DateTime.utc(
        2026,
        12,
        1,
        2,
        30,
      ).subtract(const Duration(hours: 9)).millisecondsSinceEpoch;
      final midnightDay = StudyDateUtils.dayIndexFromEpochMs(
        earlyDec1Ms,
        dayStart: '00:00',
      );
      final shiftedDay = StudyDateUtils.dayIndexFromEpochMs(
        earlyDec1Ms,
        dayStart: '04:00',
      );
      expect(midnightDay, 701);
      expect(shiftedDay, 701 - 1);
    });
  });
}
