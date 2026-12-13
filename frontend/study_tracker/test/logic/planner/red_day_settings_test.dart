// 기능: 빨간 날 설정
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:540, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:512, spec/decisions.md:95
// 옮기기 전: test/red_day_marks_at_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AT-1: 빨간 날 [기본 색 | 직접 고른 색 | 미표기]. 선택 칸은 프라임
// 바탕 + 흰 글자, 직접 고른 색은 색 고르기 창(팔레트 + 자유 선택), 공휴일이
// 요일보다 먼저.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/models/korean_holidays.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/red_days.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  appRouter.go(AppPage.plannerDesign.path);
  await AppHarness.settle(t);
  return h;
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
}

Color? _fill(WidgetTester t, String key) => t
    .widget<Material>(
      find
          .ancestor(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(Material),
          )
          .first,
    )
    .color;

void main() {
  testWidgets('네 줄 모두 세 칸, 지금 값이 프라임 바탕', (t) async {
    final h = await _open(t);
    final c = AppColors.light;
    for (final s in DaySlot.values) {
      for (final m in DayMarkMode.values) {
        expect(find.byKey(ValueKey('red_${s.name}_${m.name}')), findsOneWidget);
      }
    }
    expect(_fill(t, 'red_saturday_none'), c.pri);
    expect(_fill(t, 'red_saturday_basic'), isNot(c.pri));
    expect(_fill(t, 'red_sunday_basic'), c.pri);
    // 켜기/끄기 스위치는 없다(옛 키)
    for (final k in ['sat', 'sun', 'holiday', 'substitute']) {
      expect(find.byKey(ValueKey('red_$k')), findsNothing);
    }
    await _tap(t, 'red_saturday_basic');
    expect(h.st.redDays.saturday, DayMark.basic);
    expect(_fill(t, 'red_saturday_basic'), c.pri);
    await _tap(t, 'red_sunday_none');
    expect(h.st.redDays.sunday, DayMark.none);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('직접 고른 색: 창에서 팔레트 칸을 누르면 그 색, 닫기는 그대로', (t) async {
    final h = await _open(t);
    await _tap(t, 'red_holiday_custom');
    expect(
      find.byKey(const ValueKey('red_holiday_color_free')),
      findsOneWidget,
    );
    await t.tap(find.text('닫기'));
    await AppHarness.settle(t);
    expect(h.st.redDays.holiday, DayMark.basic);
    await _tap(t, 'red_holiday_custom');
    await t.tap(find.byKey(const ValueKey('red_holiday_color_3')));
    await AppHarness.settle(t);
    final hex = AppColors.areaPaletteHex[3];
    expect(h.st.redDays.holiday, DayMark(DayMarkMode.custom, hex));
    final h2 = await h.relaunch();
    expect(h2.st.redDays.holiday, DayMark(DayMarkMode.custom, hex));
    await h2.dispose();
  });

  testWidgets('달력: 토요일 공휴일은 공휴일 색, 직접 고른 색이 월 보기에 그대로', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    // 토요일인 공휴일 하나
    var d = h.st.todayIndex;
    while (!(d % 7 == 5 && KoreanHolidays.kindOf(d) == HolidayKind.holiday)) {
      d++;
    }
    const hol = DayMark(DayMarkMode.custom, '#12AB34');
    h.n.setRedDays(const RedDaySettings(saturday: DayMark.basic, holiday: hol));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.month);
    h.n.setCalendarCursorDay(d);
    await AppHarness.settle(t);
    Color? colorOf(int day) => t
        .widget<Text>(
          find
              .descendant(
                of: find.byKey(ValueKey('month_day_$day')),
                matching: find.text(
                  '${StudyDateUtils.dateFromDayIndex(day).day}',
                ),
              )
              .first,
        )
        .style
        ?.color;
    expect(colorOf(d), AppColors.parseHex('#12AB34'));
    // 공휴일 아닌 같은 달 토요일은 파랑
    final month = StudyDateUtils.dateFromDayIndex(d).month;
    for (final o in [-7, 7, -14, 14]) {
      final x = d + o;
      if (StudyDateUtils.dateFromDayIndex(x).month == month &&
          KoreanHolidays.kindOf(x) == null &&
          x != h.st.todayIndex) {
        expect(colorOf(x), AppColors.light.satDay);
        break;
      }
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
