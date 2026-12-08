// issues_1208 L-2: 빨간 날 규칙(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/red_days.dart';

void main() {
  final sat = StudyDateUtils.dayIndexFromIso('2026-12-05');
  final sun = StudyDateUtils.dayIndexFromIso('2026-12-06');
  final mon = StudyDateUtils.dayIndexFromIso('2026-12-07');

  test('기본: 일요일·공휴일·대체공휴일만 빨강', () {
    const r = RedDaySettings();
    expect(r.isRed(sun, null), isTrue);
    expect(r.isRed(sat, null), isFalse);
    expect(r.isRed(mon, null), isFalse);
    expect(r.isRed(mon, HolidayKind.holiday), isTrue);
    expect(r.isRed(mon, HolidayKind.substitute), isTrue);
  });

  test('종류마다 따로 끄고 켬: 대체공휴일을 끄면 원래 공휴일만', () {
    const r = RedDaySettings(saturday: true, sunday: false, substitute: false);
    expect(r.isRed(sat, null), isTrue);
    expect(r.isRed(sun, null), isFalse);
    expect(r.isRed(mon, HolidayKind.holiday), isTrue);
    expect(r.isRed(mon, HolidayKind.substitute), isFalse);
    const off = RedDaySettings(sunday: false, holiday: false);
    expect(off.isRed(sun, HolidayKind.holiday), isFalse);
  });

  test('저장·불러오기, v24 → v25는 기본값으로', () {
    const r = RedDaySettings(saturday: true, holiday: false);
    expect(RedDaySettings.fromJson(r.toJson()), r);
    final out = migrateAppStateJson({'schemaVersion': 24});
    expect(out['schemaVersion'], greaterThanOrEqualTo(25));
    expect(
      RedDaySettings.fromJson(Map<String, dynamic>.from(out['redDays'] as Map)),
      const RedDaySettings(),
    );
  });
}
