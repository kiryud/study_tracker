// issues_1208 L-4, issues_1208b AT-2: 반복 규칙·날짜 항목·D-day(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/calendar_marks.dart';

int _d(String iso) => StudyDateUtils.dayIndexFromIso(iso);

/// [from]~[to] 사이 일정이 드는 날('MM-DD')
List<String> _hits(RepeatRule e, String from, String to) => [
  for (var d = _d(from); d <= _d(to); d++)
    if (e.occursOn(d)) StudyDateUtils.isoFromDayIndex(d).substring(5),
];

void main() {
  group('반복 일정', () {
    test('매년(월·일)', () {
      final e = RepeatRule(repeat: .yearly, monthList: [3], day: 15);
      expect(_hits(e, '2026-01-01', '2027-12-31'), ['03-15', '03-15']);
    });

    test('매월(일): 31일은 31일이 있는 달에만, 미루지 않음', () {
      final e = RepeatRule(repeat: .monthly, day: 31);
      expect(_hits(e, '2026-01-01', '2026-06-30'), ['01-31', '03-31', '05-31']);
    });

    test('특정 달들(1·7월 25일), 주말이어도 그대로', () {
      final e = RepeatRule(repeat: .months, monthList: [1, 7], day: 25);
      // 2026-07-25는 토요일
      expect(_hits(e, '2026-01-01', '2026-12-31'), ['01-25', '07-25']);
    });

    test('규칙형: 3월부터 3개월마다 = 분기 마지막 달', () {
      final e = RepeatRule(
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
      final last = RepeatRule(repeat: .monthly, day: 0, fromEnd: true);
      expect(_hits(last, '2028-02-01', '2028-04-30'), [
        '02-29',
        '03-31',
        '04-30',
      ]);
      final before = RepeatRule(repeat: .monthly, day: 2, fromEnd: true);
      expect(_hits(before, '2027-02-01', '2027-03-31'), ['02-26', '03-29']);
    });

    test('매년 2월 29일은 윤년에만', () {
      final e = RepeatRule(repeat: .yearly, monthList: [2], day: 29);
      expect(_hits(e, '2027-01-01', '2028-12-31'), ['02-29']);
    });
  });

  group('날짜 항목', () {
    DateItem item(DateItemWhen w) =>
        DateItem(id: 'i', name: '항목', colorHex: '#2F63D8', when: w);

    test('하루·기간', () {
      final one = item(OnceDays(_d('2026-12-08'), _d('2026-12-08')));
      expect(one.occursOn(_d('2026-12-08')), isTrue);
      expect(one.occursOn(_d('2026-12-09')), isFalse);
      final span = item(OnceDays(_d('2026-12-08'), _d('2026-12-10')));
      expect(
        [
          for (var d = _d('2026-12-07'); d <= _d('2026-12-11'); d++)
            span.occursOn(d),
        ],
        [false, true, true, true, false],
      );
    });

    test('반복 + 기간: 매년 5월 20일부터 3일', () {
      final e = item(
        Repeating(RepeatRule(repeat: .yearly, monthList: [5], day: 20), 3),
      );
      final hits = [
        for (var d = _d('2026-05-18'); d <= _d('2026-05-24'); d++)
          if (e.occursOn(d)) StudyDateUtils.isoFromDayIndex(d).substring(5),
      ];
      expect(hits, ['05-20', '05-21', '05-22']);
    });

    test('저장·불러오기(두 가지 때)', () {
      for (final w in <DateItemWhen>[
        const OnceDays(10, 12),
        Repeating(RepeatRule(repeat: .months, monthList: [1, 7], day: 25), 2),
      ]) {
        expect(DateItem.fromJson(item(w).toJson()), item(w));
      }
    });
  });

  group('D-day', () {
    final base = _d('2027-11-18');
    DDay dd(DDayCount c) => DDay(id: 'd', name: '수능', baseDay: base, count: c);

    test('남은 날: 기준일 D-day, 전에는 날마다 D-n, 후는 없음', () {
      final d = dd(DDayCount.before);
      expect(d.countOn(base), 'D-day');
      expect(d.countOn(base - 1), 'D-1');
      expect(d.countOn(base - 49), 'D-49');
      expect(d.countOn(base + 50), isNull);
    });

    test('지난 날: 후 D+n만', () {
      final d = dd(DDayCount.after);
      expect(d.countOn(base), 'D-day');
      expect(d.countOn(base + 1), 'D+1');
      expect(d.countOn(base + 100), 'D+100');
      expect(d.countOn(base - 50), isNull);
    });

    test('둘 다', () {
      final d = dd(DDayCount.both);
      expect(d.countOn(base - 50), 'D-50');
      expect(d.countOn(base + 50), 'D+50');
      expect(DDay.fromJson(d.toJson()), d);
      expect(d.toJson().containsKey('step'), isFalse);
    });
  });

  group('날짜 항목 n일마다', () {
    final base = _d('2026-12-01');
    DateItem item(int span) => DateItem(
      id: 'e',
      name: '만난 날',
      colorHex: '#2F63D8',
      when: EveryNDays(baseDay: base, stepDays: 100, spanDays: span),
    );

    test('기준일, 기준일 + n, + 2n …에만 들고 기준일 전에는 없다', () {
      final e = item(1);
      for (final k in [0, 100, 200, 1000]) {
        expect(e.occursOn(base + k), isTrue, reason: '$k');
      }
      for (final k in [1, 99, 101, -100, -1]) {
        expect(e.occursOn(base + k), isFalse, reason: '$k');
      }
    });

    test('길이 2일이면 드는 날과 그다음 날', () {
      final e = item(2);
      expect(e.occursOn(base + 100), isTrue);
      expect(e.occursOn(base + 101), isTrue);
      expect(e.occursOn(base + 102), isFalse);
      expect(e.occursOn(base - 1), isFalse);
    });

    test('저장했다 읽어도 같다', () {
      expect(DateItem.fromJson(item(3).toJson()), item(3));
    });
  });

  test('37 → 38: D-day의 간격(step)을 뺀다', () {
    final out = migrateAppStateJson({
      'schemaVersion': 37,
      'ddays': [
        {'id': 'd', 'name': '수능', 'baseDay': 700, 'step': 7, 'count': 'before'},
      ],
    });
    expect(out['schemaVersion'], AppState.schemaVersion);
    expect(out['ddays'], [
      {'id': 'd', 'name': '수능', 'baseDay': 700, 'count': 'before'},
    ]);
  });

  test('v25 → 지금은 빈 목록', () {
    final out = migrateAppStateJson({'schemaVersion': 25});
    expect(out['dateItems'], isEmpty);
    expect(out['ddays'], isEmpty);
    expect(out.containsKey('recurringEvents'), isFalse);
  });

  test('v34 → v35: 반복 일정 → 반복 날짜 항목(색 자동, 서로 다름), D-day 두 방향', () {
    final out = migrateAppStateJson({
      'schemaVersion': 34,
      'recurringEvents': [
        {
          'id': 'a',
          'name': '부가세',
          'repeat': 'months',
          'monthList': [1, 7],
          'step': 1,
          'startMonth': 1,
          'day': 25,
          'fromEnd': false,
        },
        {
          'id': 'b',
          'name': '월말',
          'repeat': 'monthly',
          'monthList': <int>[],
          'step': 1,
          'startMonth': 1,
          'day': 0,
          'fromEnd': true,
        },
      ],
      'ddays': [
        {'id': 'd', 'name': '수능', 'baseDay': 700, 'step': 7},
      ],
    });
    expect(out['schemaVersion'], greaterThanOrEqualTo(35));
    expect(out.containsKey('recurringEvents'), isFalse);
    final items = [
      for (final e in out['dateItems'] as List)
        DateItem.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    expect(items.map((e) => e.name), ['부가세', '월말']);
    expect(
      items.first.when,
      Repeating(RepeatRule(repeat: .months, monthList: [1, 7], day: 25), 1),
    );
    expect(items[0].colorHex, isNot(items[1].colorHex));
    final d = DDay.fromJson(
      Map<String, dynamic>.from((out['ddays'] as List).single as Map),
    );
    expect(d.count, DDayCount.both);
  });

  test('v35 → v36: 시각 있던 날짜 항목은 날짜만 남긴다(하루 시작 시각 기준)', () {
    final d = _d('2026-12-08');
    final out = migrateAppStateJson({
      'schemaVersion': 35,
      'dayStartTime': '04:00',
      'dateItems': [
        {
          'id': 't',
          'name': '면접',
          'colorHex': '#5E35B1',
          'when': {
            'kind': 'timed',
            // 12/8 22:00 ~ 12/10 03:00 → 하루 시작 04:00 기준 12/8~12/9
            'startMs': StudyDateUtils.epochMsAt(d, 22 * 60),
            'endMs': StudyDateUtils.epochMsAt(d + 2, 3 * 60),
          },
        },
        {
          'id': 'k',
          'name': '그대로',
          'colorHex': '#00897B',
          'when': {'kind': 'days', 'startDay': d, 'endDay': d},
        },
      ],
    });
    expect(out['schemaVersion'], AppState.schemaVersion);
    final items = [
      for (final e in out['dateItems'] as List)
        DateItem.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
    expect(items.map((e) => e.when), [OnceDays(d, d + 1), OnceDays(d, d)]);
    expect(items.first.name, '면접');
    expect(migrateAppStateJson(Map.of(out)), out, reason: '여러 번 불러도 같음');
  });
}
