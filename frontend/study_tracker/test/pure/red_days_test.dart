// issues_1208 L-2, issues_1208b AT-1: 날짜 글자 표시 규칙(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/red_days.dart';

void main() {
  final sat = StudyDateUtils.dayIndexFromIso('2026-12-05');
  final sun = StudyDateUtils.dayIndexFromIso('2026-12-06');
  final mon = StudyDateUtils.dayIndexFromIso('2026-12-07');
  const custom = DayMark(DayMarkMode.custom, '#12AB34');

  test('기본: 일요일·공휴일·대체공휴일만 기본 색, 토요일 미표기', () {
    const r = RedDaySettings();
    expect(r.markOf(sun, null), (slot: DaySlot.sunday, mark: DayMark.basic));
    expect(r.markOf(sat, null), isNull);
    expect(r.markOf(mon, null), isNull);
    expect(r.markOf(mon, HolidayKind.holiday)?.slot, DaySlot.holiday);
    expect(r.markOf(mon, HolidayKind.substitute)?.slot, DaySlot.substitute);
  });

  test('우선순위: 공휴일·대체공휴일 > 토·일', () {
    const r = RedDaySettings(saturday: DayMark.basic, holiday: custom);
    // 토요일이 공휴일이면 공휴일 표시
    expect(r.markOf(sat, HolidayKind.holiday), (
      slot: DaySlot.holiday,
      mark: custom,
    ));
    expect(r.markOf(sat, null)?.slot, DaySlot.saturday);
    // 공휴일을 미표기로 두면 그날의 요일 표시로
    const off = RedDaySettings(holiday: DayMark.none);
    expect(off.markOf(sun, HolidayKind.holiday)?.slot, DaySlot.sunday);
    expect(off.markOf(mon, HolidayKind.holiday), isNull);
  });

  test('요일 머리는 요일 표시만', () {
    const r = RedDaySettings(saturday: custom, sunday: DayMark.none);
    expect(r.weekdayMarkOf(5), (slot: DaySlot.saturday, mark: custom));
    expect(r.weekdayMarkOf(6), isNull);
    expect(r.weekdayMarkOf(0), isNull);
  });

  test('저장·불러오기', () {
    const r = RedDaySettings(saturday: custom, holiday: DayMark.none);
    expect(RedDaySettings.fromJson(r.toJson()), r);
  });

  test('v24 → 지금: 기본값(토요일 미표기, 나머지 기본 색)', () {
    final out = migrateAppStateJson({'schemaVersion': 24});
    expect(
      RedDaySettings.fromJson(Map<String, dynamic>.from(out['redDays'] as Map)),
      const RedDaySettings(),
    );
  });

  test('v33 → v34: 켜짐 → 기본 색, 꺼짐 → 미표기', () {
    final out = migrateAppStateJson({
      'schemaVersion': 33,
      'redDays': {
        'saturday': true,
        'sunday': false,
        'holiday': true,
        'substitute': false,
      },
    });
    expect(out['schemaVersion'], greaterThanOrEqualTo(34));
    expect(
      RedDaySettings.fromJson(Map<String, dynamic>.from(out['redDays'] as Map)),
      const RedDaySettings(
        saturday: DayMark.basic,
        sunday: DayMark.none,
        holiday: DayMark.basic,
        substitute: DayMark.none,
      ),
    );
  });
}
