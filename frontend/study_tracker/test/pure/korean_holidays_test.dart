// issues_1208 L-3: 한국 공휴일·대체공휴일 계산을 실제 날짜와 비교(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/korean_holidays.dart';
import 'package:study_tracker/models/red_days.dart';

String _md(int day) {
  final d = StudyDateUtils.dateFromDayIndex(day);
  return '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// 그해 공휴일: 'MM-DD', 대체공휴일은 'MM-DD*'
List<String> _year(int y) {
  final m = KoreanHolidays.yearOf(y);
  final days = m.keys.toList()..sort();
  return [
    for (final d in days)
      '${_md(d)}${m[d]!.kind == HolidayKind.substitute ? '*' : ''}',
  ];
}

int _day(String iso) => StudyDateUtils.dayIndexFromIso(iso);

void main() {
  group('음력 공휴일(설날·부처님오신날·추석 당일)', () {
    // 한국천문연구원 월력요항 기준 실제 날짜
    const seollal = {
      2015: '02-19',
      2016: '02-08',
      2017: '01-28',
      2018: '02-16',
      2019: '02-05',
      2020: '01-25',
      2021: '02-12',
      2022: '02-01',
      2023: '01-22',
      2024: '02-10',
      2025: '01-29',
      2026: '02-17',
      2027: '02-07',
      2028: '01-27',
      2029: '02-13',
      2030: '02-03',
    };
    const buddha = {
      2015: '05-25',
      2016: '05-14',
      2017: '05-03',
      2018: '05-22',
      2019: '05-12',
      2020: '04-30',
      2021: '05-19',
      2022: '05-08',
      2023: '05-27',
      2024: '05-15',
      2025: '05-05',
      2026: '05-24',
      2027: '05-13',
      2028: '05-02',
      2029: '05-20',
      2030: '05-09',
    };
    const chuseok = {
      2015: '09-27',
      2016: '09-15',
      2017: '10-04',
      2018: '09-24',
      2019: '09-13',
      2020: '10-01',
      2021: '09-21',
      2022: '09-10',
      2023: '09-29',
      2024: '09-17',
      2025: '10-06',
      2026: '09-25',
      2027: '09-15',
      2028: '10-03',
      2029: '09-22',
      2030: '09-12',
    };
    for (final y in seollal.keys) {
      test('$y', () {
        String? named(String name) {
          final hit = KoreanHolidays.yearOf(
            y,
          ).values.where((h) => h.name.split(', ').contains(name));
          return hit.isEmpty ? null : _md(hit.first.day);
        }

        expect(named('설날'), seollal[y]);
        expect(named('부처님오신날'), buddha[y]);
        expect(named('추석'), chuseok[y]);
      });
    }
  });

  group('한 해 전체(공휴일 + 대체공휴일*), 임시공휴일 제외', () {
    const expected = {
      2017: [
        '01-01',
        '01-27',
        '01-28',
        '01-29',
        '01-30*',
        '03-01',
        '05-03',
        '05-05',
        '06-06',
        '08-15',
        '10-03',
        '10-04',
        '10-05',
        '10-06*',
        '10-09',
        '12-25',
      ],
      2021: [
        '01-01',
        '02-11',
        '02-12',
        '02-13',
        '03-01',
        '05-05',
        '05-19',
        '06-06',
        '08-15',
        '08-16*',
        '09-20',
        '09-21',
        '09-22',
        '10-03',
        '10-04*',
        '10-09',
        '10-11*',
        '12-25',
      ],
      2022: [
        '01-01',
        '01-31',
        '02-01',
        '02-02',
        '03-01',
        '05-05',
        '05-08',
        '06-06',
        '08-15',
        '09-09',
        '09-10',
        '09-11',
        '09-12*',
        '10-03',
        '10-09',
        '10-10*',
        '12-25',
      ],
      2023: [
        '01-01',
        '01-21',
        '01-22',
        '01-23',
        '01-24*',
        '03-01',
        '05-05',
        '05-27',
        '05-29*',
        '06-06',
        '08-15',
        '09-28',
        '09-29',
        '09-30',
        '10-03',
        '10-09',
        '12-25',
      ],
      2024: [
        '01-01',
        '02-09',
        '02-10',
        '02-11',
        '02-12*',
        '03-01',
        '05-05',
        '05-06*',
        '05-15',
        '06-06',
        '08-15',
        '09-16',
        '09-17',
        '09-18',
        '10-03',
        '10-09',
        '12-25',
      ],
      2025: [
        '01-01',
        '01-28',
        '01-29',
        '01-30',
        '03-01',
        '03-03*',
        '05-05',
        '05-06*',
        '06-06',
        '08-15',
        '10-03',
        '10-05',
        '10-06',
        '10-07',
        '10-08*',
        '10-09',
        '12-25',
      ],
      2026: [
        '01-01',
        '02-16',
        '02-17',
        '02-18',
        '03-01',
        '03-02*',
        '05-05',
        '05-24',
        '05-25*',
        '06-06',
        '08-15',
        '08-17*',
        '09-24',
        '09-25',
        '09-26',
        '10-03',
        '10-05*',
        '10-09',
        '12-25',
      ],
    };
    for (final MapEntry(key: y, value: days) in expected.entries) {
      test('$y', () => expect(_year(y), days));
    }
  });

  test('공휴일과 대체공휴일은 구분된 값', () {
    expect(KoreanHolidays.kindOf(_day('2026-03-01')), HolidayKind.holiday);
    expect(KoreanHolidays.kindOf(_day('2026-03-02')), HolidayKind.substitute);
    expect(KoreanHolidays.kindOf(_day('2026-03-03')), isNull);
    expect(KoreanHolidays.of(_day('2026-03-02'))!.name, contains('3·1절'));
  });

  test('대체공휴일 시행 전에는 대체 없음(2020 개천절 토요일, 2022 성탄절 일요일)', () {
    expect(KoreanHolidays.kindOf(_day('2020-10-05')), isNull);
    expect(KoreanHolidays.kindOf(_day('2022-12-26')), isNull);
  });

  test('먼 해도 계산된다(범위 제한 없음): 설날은 1월 21일~2월 20일', () {
    for (final y in [1990, 2050, 2100, 2200]) {
      final s = KoreanHolidays.yearOf(
        y,
      ).values.firstWhere((h) => h.name.split(', ').contains('설날'));
      final d = StudyDateUtils.dateFromDayIndex(s.day);
      final md = d.month * 100 + d.day;
      expect(md, inInclusiveRange(121, 220), reason: '$y');
    }
  });
}
