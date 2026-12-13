// 기능: 날짜 항목: 달력 날짜 칸의 점
// 근거: spec/decisions.md:97, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:539
// 옮기기 전: test/date_item_dots_at_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AT-3: 날짜 항목은 달력 날짜 칸 오른쪽 위 색 점(첫 항목이 맨
// 오른쪽, 세 개까지 점, 네 개 이상이면 점 2 + '+'), 날짜 글자 색은 그대로.
// ∞ 보기 특이사항 열의 그 주 칸을 누르면 그 주 항목이 목록으로 나온다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_marks.dart';
import 'package:study_tracker/ui/widget/common/calendar_marks_ui.dart';

import '../../helpers/app_harness.dart';

const _hex = ['#CF4A3F', '#43A047', '#2F63D8', '#AD1457'];

void _add(AppHarness h, int n, int day) {
  for (var i = 0; i < n; i++) {
    h.n.saveDateItem(
      DateItem(
        id: 'it$i',
        name: '항목 $i',
        colorHex: _hex[i],
        when: OnceDays(day, day),
      ),
    );
  }
}

Future<AppHarness> _planner(WidgetTester t, CalendarViewMode mode) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(mode);
  await AppHarness.settle(t);
  return h;
}

/// [scope] 안 점 자리들(오른쪽부터): 색 또는 '+'
List<Object> _slots(WidgetTester t, Finder scope) {
  final found = find.descendant(
    of: scope,
    matching: find.byWidgetPredicate(
      (w) =>
          w is SizedBox &&
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('item_dot_'),
    ),
  );
  final els = found.evaluate().toList()
    ..sort(
      (a, b) => t
          .getCenter(find.byWidget(b.widget))
          .dx
          .compareTo(t.getCenter(find.byWidget(a.widget)).dx),
    );
  return [
    for (final e in els)
      if ((e.widget.key! as ValueKey<String>).value == 'item_dot_plus')
        '+'
      else
        ((e.widget as SizedBox).child! as DecoratedBox).decoration
                is BoxDecoration
            ? (((e.widget as SizedBox).child! as DecoratedBox).decoration
                      as BoxDecoration)
                  .color!
            : '?',
  ];
}

void main() {
  test('자리: 3개까지 점, 4개 이상이면 점 2 + (+)', () {
    const a = Color(0xFF000001), b = Color(0xFF000002);
    const c = Color(0xFF000003), d = Color(0xFF000004);
    expect(DateItemDots.slotsOf([a]), [a]);
    expect(DateItemDots.slotsOf([a, b, c]), [a, b, c]);
    expect(DateItemDots.slotsOf([a, b, c, d]), [a, b, null]);
  });

  for (final n in [1, 3, 4]) {
    testWidgets('∞ 보기: 항목 $n개 → 오른쪽부터 첫 항목, 크기는 칸 비율', (t) async {
      final h = await _planner(t, CalendarViewMode.infinite);
      final today = h.st.todayIndex;
      final before = t
          .widget<Text>(
            find.descendant(
              of: find.byKey(ValueKey('inf_day_$today')),
              matching: find.text(
                '${StudyDateUtils.dateFromDayIndex(today).day}',
              ),
            ),
          )
          .style
          ?.color;
      _add(h, n, today);
      await AppHarness.settle(t);
      final scope = find.byKey(ValueKey('inf_items_$today'));
      expect(scope, findsOneWidget);
      final want = <Object>[
        for (final x in _hex.take(n > 3 ? 2 : n)) AppColors.parseHex(x),
        if (n > 3) '+',
      ];
      expect(_slots(t, scope), want);
      // 날짜 글자 색은 그대로(AT-1 규칙만)
      final after = t
          .widget<Text>(
            find.descendant(
              of: find.byKey(ValueKey('inf_day_$today')),
              matching: find.text(
                '${StudyDateUtils.dateFromDayIndex(today).day}',
              ),
            ),
          )
          .style
          ?.color;
      expect(after, before);
      // 점 지름 = 칸 × 비율, 칸 오른쪽 위 안쪽
      final cell = t.getRect(find.byKey(ValueKey('inf_day_$today')));
      final dots = t.getRect(scope);
      expect(dots.height, closeTo(cell.width * DateItemDots.dotRatio, 0.5));
      expect(dots.right, lessThan(cell.right));
      expect(dots.top, lessThan(cell.center.dy));
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

  testWidgets('연·월·주·일 보기에도 점', (t) async {
    final h = await _planner(t, CalendarViewMode.month);
    final today = h.st.todayIndex;
    _add(h, 2, today);
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('month_items_$today')), findsOneWidget);
    h.n.setCalendarViewMode(.year);
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('year_items_$today')), findsOneWidget);
    h.n.setCalendarViewMode(.week);
    await AppHarness.settle(t);
    expect(_slots(t, find.byKey(ValueKey('grid_items_$today'))), hasLength(2));
    h.n.setCalendarViewMode(.day);
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('grid_items_$today')), findsOneWidget);
    // 항목 없는 날은 점이 없다
    expect(_slots(t, find.byKey(ValueKey('grid_items_${today + 1}'))), isEmpty);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('∞ 특이사항 열: 그 주 칸을 누르면 그 주 항목 목록', (t) async {
    final h = await _planner(t, CalendarViewMode.infinite);
    final today = h.st.todayIndex;
    h.n.saveDateItem(
      DateItem(
        id: 'fam',
        name: '가족 기념일',
        colorHex: '#AD1457',
        when: OnceDays(today, today),
      ),
    );
    await AppHarness.settle(t);
    final cell = find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String> || !k.value.startsWith('inf_special_')) {
        return false;
      }
      final s = int.tryParse(k.value.substring('inf_special_'.length));
      return s != null && s <= today && today <= s + 6;
    });
    expect(cell, findsOneWidget);
    await t.tap(cell);
    await AppHarness.settle(t);
    final date = StudyDateUtils.dateFromDayIndex(today);
    expect(
      find.text('${date.day}일(${StudyDateUtils.weekdayOf(today)}) 가족 기념일'),
      findsOneWidget,
    );
    expect(find.byKey(ValueKey('week_item_fam_$today')), findsOneWidget);
    await t.tap(find.text('닫기'));
    await AppHarness.settle(t);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
