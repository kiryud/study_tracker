// 기능: 월 보기: 공휴일·대체공휴일 표시
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:540, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:512, spec/decisions.md:95
// 옮기기 전: test/holidays_l3_test.dart
//
// 옮기기 전 머리말:
// issues_1208 L-3: 공휴일·대체공휴일이 빨간 날 토글대로 캘린더에 보임
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/korean_holidays.dart';
import 'package:study_tracker/models/red_days.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('월 보기: 공휴일·대체공휴일 빨강, 대체공휴일만 끄면 원래 공휴일만', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.month);
    // 계산으로 찾은 평일 공휴일·평일 대체공휴일이 함께 있는 달
    final today = h.st.todayIndex;
    final year = StudyDateUtils.dateFromDayIndex(today).year;
    bool weekday(int d) => d % 7 < 5;
    final holidays = KoreanHolidays.yearOf(year).values.toList();
    final sub = holidays.firstWhere(
      (x) => x.kind == HolidayKind.substitute && weekday(x.day),
    );
    final month = StudyDateUtils.dateFromDayIndex(sub.day).month;
    final hol = holidays.firstWhere(
      (x) =>
          x.kind == HolidayKind.holiday &&
          weekday(x.day) &&
          StudyDateUtils.dateFromDayIndex(x.day).month == month,
      orElse: () => holidays.firstWhere(
        (x) => x.kind == HolidayKind.holiday && weekday(x.day),
      ),
    );
    h.n.setCalendarCursorDay(sub.day);
    await AppHarness.settle(t);
    final c = AppColors.light;
    Color? colorOf(int d) {
      final txt = find.descendant(
        of: find.byKey(ValueKey('month_day_$d')),
        matching: find.text('${StudyDateUtils.dateFromDayIndex(d).day}'),
      );
      return t.widget<Text>(txt.first).style?.color;
    }

    expect(colorOf(sub.day), c.redDay);
    h.n.setRedDays(h.st.redDays.withSlot(DaySlot.substitute, DayMark.none));
    await AppHarness.settle(t);
    expect(colorOf(sub.day), c.ink);
    if (StudyDateUtils.dateFromDayIndex(hol.day).month == month) {
      expect(colorOf(hol.day), c.redDay);
      h.n.setRedDays(h.st.redDays.withSlot(DaySlot.holiday, DayMark.none));
      await AppHarness.settle(t);
      expect(colorOf(hol.day), c.ink);
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
