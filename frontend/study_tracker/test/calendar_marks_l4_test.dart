// issues_1208 L-4: 디자인 설정에서 D-day·반복 일정을 넣고 고치고 지우면
// 캘린더 날짜 칸에 한 줄로 보인다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import 'helpers/app_harness.dart';

Future<void> _scrollTo(WidgetTester t, Finder f) async {
  if (f.evaluate().isNotEmpty) return t.ensureVisible(f);
  final list = find.descendant(
    of: find.byKey(const ValueKey('planner_design_list')),
    matching: find.byType(Scrollable),
  );
  // 위에서부터 내려가며 찾는다(지나간 항목은 목록이 치워 둠)
  t.state<ScrollableState>(list.first).position.jumpTo(0);
  await t.pump();
  await t.scrollUntilVisible(f, 200, scrollable: list.first);
}

Future<void> _tapIn(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await _scrollTo(t, f);
  final btn = find.descendant(of: f, matching: find.byType(TextButton));
  await t.tap(btn.evaluate().isEmpty ? f : btn);
  await AppHarness.settle(t);
}

void main() {
  testWidgets('넣기 → 월·주 보기 표시 → 고치기 → 지우기', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    final today = h.st.todayIndex;
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.calendar);
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('planner_design')));
    await AppHarness.settle(t);

    // D-day: 기준일 기본값 오늘, 간격 비우면 저장 못 함
    await _tapIn(t, 'dday_add');
    await t.enterText(find.byKey(const ValueKey('dday_name')), '시험');
    await AppHarness.settle(t);
    final save = find.byKey(const ValueKey('dday_save'));
    expect(t.widget<FilledButton>(save).onPressed, isNull);
    await t.enterText(find.byKey(const ValueKey('dday_step')), '7');
    await AppHarness.settle(t);
    await t.tap(save);
    await AppHarness.settle(t);
    expect(h.st.ddays.single.baseDay, today);
    expect(h.st.ddays.single.step, 7);

    // 반복 일정: 기본값 매년 오늘의 월·일
    await _tapIn(t, 'event_add');
    await t.enterText(find.byKey(const ValueKey('event_name')), '기념일');
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('event_save')));
    await AppHarness.settle(t);
    final date = StudyDateUtils.dateFromDayIndex(today);
    expect(h.st.recurringEvents.single.monthList, [date.month]);
    expect(h.st.recurringEvents.single.day, date.day);
    expect(h.st.marksOn(today), ['D-day 시험', '기념일']);
    expect(h.st.marksOn(today - 7), ['D-7 시험']);
    expect(h.st.marksOn(today + 7), ['+7 시험']);

    // 월 보기: 오늘 칸 한 줄
    await t.tap(
      find
          .descendant(
            of: find.byType(AppBar),
            matching: find.byType(IconButton),
          )
          .first,
    );
    await AppHarness.settle(t);
    h.n.setCalendarViewMode(.month);
    await AppHarness.settle(t);
    final m = t.widget<Text>(find.byKey(ValueKey('month_marks_$today')));
    expect(m.data, 'D-day 시험 · 기념일');
    expect(m.maxLines, 1);
    h.n.setCalendarViewMode(.week);
    await AppHarness.settle(t);
    expect(
      t.widget<Text>(find.byKey(ValueKey('grid_marks_$today'))).data,
      'D-day 시험 · 기념일',
    );
    h.n.setCalendarViewMode(.year);
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('year_mark_$today')), findsOneWidget);
    expect(find.byKey(ValueKey('year_mark_${today + 1}')), findsNothing);

    // 고치기: 이름 바꾸기, 지우기는 확인 뒤
    await t.tap(find.byKey(const ValueKey('planner_design')));
    await AppHarness.settle(t);
    await _tapIn(t, 'event_row_${h.st.recurringEvents.single.id}');
    await t.enterText(find.byKey(const ValueKey('event_name')), '결혼기념일');
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('event_save')));
    await AppHarness.settle(t);
    expect(h.st.recurringEvents.single.name, '결혼기념일');
    await _tapIn(t, 'dday_row_${h.st.ddays.single.id}');
    await t.tap(find.byKey(const ValueKey('dday_delete')));
    await AppHarness.settle(t);
    expect(h.st.ddays, hasLength(1)); // 아직 확인 전
    await t.tap(find.byKey(const ValueKey('mark_delete_confirm')));
    await AppHarness.settle(t);
    expect(h.st.ddays, isEmpty);
    expect(h.st.marksOn(today), ['결혼기념일']);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
