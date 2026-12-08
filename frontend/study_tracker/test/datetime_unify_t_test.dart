// issues_1208 T-3·T-5: 시간 범위 입력은 시작·끝 일시. 끝 날짜를 다음 날로 넣어
// 저장한다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_entries.dart';

import 'helpers/app_harness.dart';

const _min = 60 * 1000;

/// 날짜 버튼 [key]를 눌러 달력에서 그달의 [day]일을 고른다
Future<void> _pickDate(WidgetTester t, String key, int day) async {
  await t.tap(find.byKey(ValueKey(key)));
  await AppHarness.settle(t);
  final picker = find.byType(DatePickerDialog);
  await t.tap(find.descendant(of: picker, matching: find.text('$day')).last);
  await AppHarness.settle(t);
  await t.tap(find.descendant(of: picker, matching: find.text('OK')));
  await AppHarness.settle(t);
}

void main() {
  testWidgets('기록 고치기: 끝 날짜를 다음 날로 넣어 저장', (t) async {
    final h = await AppHarness.launch(t);
    final today = h.st.todayIndex;
    // 오늘 20:00–21:00 측정, 이틀 뒤로 시계를 옮김(미래 기록 막기에 안 걸리게)
    h.jumpWallClock(StudyDateUtils.epochMsAt(today, 20 * 60) - h.wallNow);
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
    h.n.startOrTogglePauseTimer();
    h.jumpWallClock(60 * _min);
    h.n.stopActiveTimer();
    h.n.finalizeStopResult(registerToPlanner: false);
    final id = h.st.trackerLogs.last.id;
    h.jumpWallClock(2 * 24 * 60 * _min);
    h.n.setTrackerSubTab(TrackerSubTab.log);
    await AppHarness.settle(t);
    await t.tap(find.byKey(ValueKey('log_$id')));
    await AppHarness.settle(t);

    final next = StudyDateUtils.dateFromDayIndex(today + 1);
    await _pickDate(t, 'log_edit_end_date', next.day);
    await t.enterText(find.byKey(const ValueKey('log_edit_end_time')), '01:30');
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('log_edit_note')), findsNothing);
    await t.tap(find.byKey(const ValueKey('log_edit_save')));
    await AppHarness.settle(t);
    final log = h.st.trackerLogs.firstWhere((l) => l.id == id);
    expect(log.startMs, StudyDateUtils.epochMsAt(today, 20 * 60));
    expect(log.endMs, StudyDateUtils.epochMsAt(today + 1, 90));
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('기록 고치기: 끝이 시작보다 이르거나 미래면 칸 아래 한 줄, 저장 막힘', (t) async {
    final h = await AppHarness.launch(t);
    final today = h.st.todayIndex;
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
    h.n.startOrTogglePauseTimer();
    h.jumpWallClock(10 * _min);
    h.n.stopActiveTimer();
    h.n.finalizeStopResult(registerToPlanner: false);
    final log = h.st.trackerLogs.last;
    h.n.setTrackerSubTab(TrackerSubTab.log);
    await AppHarness.settle(t);
    await t.tap(find.byKey(ValueKey('log_${log.id}')));
    await AppHarness.settle(t);
    FilledButton save() =>
        t.widget<FilledButton>(find.byKey(const ValueKey('log_edit_save')));
    // 끝 = 시작 시각 → 끝이 시작보다 뒤여야
    await t.enterText(
      find.byKey(const ValueKey('log_edit_end_time')),
      StudyDateUtils.formatHmFromEpochMs(log.startMs),
    );
    await AppHarness.settle(t);
    expect(find.text('끝이 시작보다 뒤여야 해요.'), findsOneWidget);
    expect(save().onPressed, isNull);
    // 다음 날 → 미래
    final next = StudyDateUtils.dateFromDayIndex(today + 1);
    await _pickDate(t, 'log_edit_end_date', next.day);
    expect(find.text('기록은 지금보다 뒤일 수 없어요.'), findsOneWidget);
    expect(save().onPressed, isNull);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('플래너 기록 입력: 하루 시작 시각을 넘는 기록을 넣고 두 날에 나뉨', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    final d = h.st.todayIndex;
    h.jumpWallClock(2 * 24 * 60 * _min);
    h.n.navigateTo(
      mainTab: .planner,
      plannerSub: .calendar,
      plannerMode: .recordAdd,
    );
    h.n.setCalendarViewMode(.month);
    h.n.setCalendarCursorDay(d);
    await AppHarness.settle(t);
    // 칸 안 칩이 아니라 날짜 숫자 줄을 누른다
    await t.tapAt(
      t.getTopLeft(find.byKey(ValueKey('month_day_$d'))) + const Offset(40, 8),
    );
    await AppHarness.settle(t);
    expect(find.text('기록 입력'), findsOneWidget);
    await t.enterText(
      find.byKey(const ValueKey('record_range_start_time')),
      '22:00',
    );
    final next = StudyDateUtils.dateFromDayIndex(d + 1);
    await _pickDate(t, 'record_range_end_date', next.day);
    await t.enterText(
      find.byKey(const ValueKey('record_range_end_time')),
      '06:00',
    );
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('record_range_note')), findsNothing);
    final before = h.st.plannerRecords.length;
    await t.tap(find.text('저장'));
    await AppHarness.settle(t);
    expect(h.st.plannerRecords.length, before + 1);
    final r = h.st.plannerRecords.last;
    expect(r.startMs, StudyDateUtils.epochMsAt(d, 22 * 60));
    expect(r.endMs, StudyDateUtils.epochMsAt(d + 1, 6 * 60));
    // 하루 시작 04:00 기준: 그 하루 22:00–04:00, 다음 하루 04:00–06:00
    expect(h.st.dayStartTime, '04:00');
    final a = calendarEntriesOn(h.st, d, CalendarShow.records);
    final b = calendarEntriesOn(h.st, d + 1, CalendarShow.records);
    expect(a.firstWhere((e) => e.id == r.id).span, (s: 18 * 60, e: 24 * 60));
    expect(b.firstWhere((e) => e.id == r.id).span, (s: 0, e: 2 * 60));
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
