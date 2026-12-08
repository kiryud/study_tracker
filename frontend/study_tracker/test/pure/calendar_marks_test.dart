// issues_1208 L-4: 반복 일정·D-day 규칙(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/calendar_marks.dart';

int _d(String iso) => StudyDateUtils.dayIndexFromIso(iso);

/// [from]~[to] 사이 일정이 드는 날('MM-DD')
List<String> _hits(RecurringEvent e, String from, String to) => [
  for (var d = _d(from); d <= _d(to); d++)
    if (e.occursOn(d)) StudyDateUtils.isoFromDayIndex(d).substring(5),
];

void main() {
  group('반복 일정', () {
    test('매년(월·일)', () {
      final e = RecurringEvent(
        id: 'a',
        name: '기념일',
        repeat: .yearly,
        monthList: [3],
        day: 15,
      );
      expect(_hits(e, '2026-01-01', '2027-12-31'), ['03-15', '03-15']);
    });

    test('매월(일): 31일은 31일이 있는 달에만, 미루지 않음', () {
      final e = RecurringEvent(id: 'a', name: 'x', repeat: .monthly, day: 31);
      expect(_hits(e, '2026-01-01', '2026-06-30'), ['01-31', '03-31', '05-31']);
    });

    test('특정 달들(1·7월 25일), 주말이어도 그대로', () {
      final e = RecurringEvent(
        id: 'a',
        name: '부가세',
        repeat: .months,
        monthList: [1, 7],
        day: 25,
      );
      // 2026-07-25는 토요일
      expect(_hits(e, '2026-01-01', '2026-12-31'), ['01-25', '07-25']);
    });

    test('규칙형: 3월부터 3개월마다 = 분기 마지막 달', () {
      final e = RecurringEvent(
        id: 'a',
        name: 'x',
        repeat: .everyN,
        step: 3,
        startMonth: 3,
        day: 0,
        fromEnd: true,
      );
      expect(_hits(e, '2026-01-01', '2026-12-31'), [
        '03-31',
        '06-30',
        '09-30',
        '12-31',
      ]);
    });

    test('상대 날짜: 매월 마지막 날·마지막 날 2일 전(윤년 2월)', () {
      final last = RecurringEvent(
        id: 'a',
        name: 'x',
        repeat: .monthly,
        day: 0,
        fromEnd: true,
      );
      expect(_hits(last, '2028-02-01', '2028-04-30'), [
        '02-29',
        '03-31',
        '04-30',
      ]);
      final before = last.copyWith(day: 2);
      expect(_hits(before, '2027-02-01', '2027-03-31'), ['02-26', '03-29']);
    });

    test('매년 2월 29일은 윤년에만', () {
      final e = RecurringEvent(
        id: 'a',
        name: 'x',
        repeat: .yearly,
        monthList: [2],
        day: 29,
      );
      expect(_hits(e, '2027-01-01', '2028-12-31'), ['02-29']);
    });
  });

  group('D-day', () {
    final dd = DDay(id: 'd', name: '수능', baseDay: _d('2027-11-18'), step: 50);

    test('기준일 D-day, 전 D-n·D-2n, 후 +n·+2n, 그 사이는 없음', () {
      expect(dd.countOn(_d('2027-11-18')), 'D-day');
      expect(dd.countOn(_d('2027-11-18') - 50), 'D-50');
      expect(dd.countOn(_d('2027-11-18') - 100), 'D-100');
      expect(dd.countOn(_d('2027-11-18') + 50), '+50');
      expect(dd.countOn(_d('2027-11-18') + 100), '+100');
      expect(dd.countOn(_d('2027-11-18') - 49), isNull);
      expect(dd.countOn(_d('2027-11-18') + 1), isNull);
    });

    test('날짜 칸 글자: D-day 먼저, 그다음 반복 일정', () {
      final e = RecurringEvent(
        id: 'a',
        name: '월말',
        repeat: .monthly,
        day: 0,
        fromEnd: true,
      );
      final day = _d('2027-11-30');
      final d2 = dd.copyWith(baseDay: day + 10, step: 10);
      expect(calendarMarksOn(day, [d2], [e]), ['D-10 수능', '월말']);
      expect(calendarMarksOn(day + 1, [d2], [e]), isEmpty);
    });
  });

  test('저장·불러오기, v25 → v26은 빈 목록', () {
    final e = RecurringEvent(
      id: 'a',
      name: 'x',
      repeat: .months,
      monthList: [1, 7],
      day: 25,
    );
    expect(RecurringEvent.fromJson(e.toJson()), e);
    final dd = DDay(id: 'd', name: 'y', baseDay: 700, step: 7);
    expect(DDay.fromJson(dd.toJson()), dd);
    final out = migrateAppStateJson({'schemaVersion': 25});
    expect(out['schemaVersion'], greaterThanOrEqualTo(26));
    expect(out['recurringEvents'], isEmpty);
    expect(out['ddays'], isEmpty);
  });
}
