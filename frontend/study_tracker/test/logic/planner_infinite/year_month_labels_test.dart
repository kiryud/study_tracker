// 기능: ∞ 보기: 왼쪽 달력 연·월 라벨
// 근거: spec/decisions.md:85
// 옮기기 전: test/infinite_labels_ai_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AI: ∞ 보기 왼쪽 달력 연·월 라벨(뼈대 설계 (최신) 456행)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_label_groups.dart';
import 'package:study_tracker/ui/pages/planner/views/infinite_calendar_view.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

const _cell = 30.0;

Future<AppHarness> _open(
  WidgetTester t, {
  PlannerUnit unit = .week,
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

Finder get _calList => find
    .descendant(
      of: find.byType(InfiniteCalendarView),
      matching: find.byType(ListView),
    )
    .first;

ScrollPosition _pos(WidgetTester t) => t
    .state<ScrollableState>(
      find.descendant(of: _calList, matching: find.byType(Scrollable)).first,
    )
    .position;

/// 왼쪽 달력 본문(스크롤 창) 위 끝
double _viewTop(WidgetTester t) => t.getRect(_calList).top;

Finder _ylab(int year) => find.byKey(ValueKey('inf_ylab_$year'));
Finder _mlab(int year, int month) =>
    find.byKey(ValueKey('inf_mlab_${year * 12 + month - 1}'));

/// 라벨이 들어 있는 묶음 칸(잘라 보이는 상자)
Rect _groupBox(WidgetTester t, Finder label) =>
    t.getRect(find.ancestor(of: label, matching: find.byType(ClipRect)).first);

/// 줄 [r]이 화면 위 끝에 오도록 스크롤(격자에 맞춘 자리라 스냅 없음)
Future<void> _scrollToRow(WidgetTester t, double offset) async {
  _pos(t).jumpTo(offset);
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  tearDown(resetTestClock);

  testWidgets('주 단위: 달마다 월 칸 하나(그 달에 시작하는 주 수만큼), 연도는 세로 4글자', (t) async {
    final h = await _open(t);
    final today = StudyDateUtils.dateFromDayIndex(h.st.todayIndex);
    // 다음 달(화면 안에 통째로 보이는 달)
    final next = DateTime.utc(today.year, today.month + 1, 1);
    final first = StudyDateUtils.dayIndexFromDate(next);
    final rowStart = StudyDateUtils.weekStartOf(first, h.st.weekStartDay);
    final firstRow = rowStart < first ? rowStart + 7 : rowStart;
    var weeks = 0;
    while (StudyDateUtils.dateFromDayIndex(firstRow + 7 * weeks).month ==
        next.month) {
      weeks++;
    }
    final lab = _mlab(next.year, next.month);
    expect(lab, findsOneWidget, reason: '줄마다 따로 쓰지 않고 하나');
    final box = _groupBox(t, lab);
    expect(box.height, weeks * _cell);
    expect(box.top, t.getRect(find.byKey(ValueKey('inf_day_$firstRow'))).top);
    expect(
      find.descendant(of: lab, matching: find.text('${next.month}')),
      findsOneWidget,
      reason: "머리에 '월'이 있으므로 숫자만(issues_1208b AW)",
    );

    final y = _ylab(today.year);
    expect(y, findsOneWidget);
    final digits = t.widgetList<Text>(
      find.descendant(of: y, matching: find.byType(Text)),
    );
    expect([for (final d in digits) d.data], '${today.year}'.split(''));
    final rects = [
      for (final e
          in find.descendant(of: y, matching: find.byType(Text)).evaluate())
        t.getRect(find.byWidget(e.widget)),
    ];
    for (var i = 1; i < rects.length; i++) {
      expect(rects[i].top, greaterThan(rects[i - 1].top), reason: '세로로 쌓임');
      expect(rects[i].center.dx, closeTo(rects[0].center.dx, 0.5));
    }
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && RegExp(r'^\d+년$').hasMatch(w.data ?? ''),
      ),
      findsNothing,
      reason: "'년'·두 자리 축약 없음",
    );
    await h.dispose();
  });

  testWidgets('스크롤: 라벨은 묶음 안에서 화면 위에 붙었다가 묶음 끝에서 밀려난다', (t) async {
    final h = await _open(t);
    final today = StudyDateUtils.dateFromDayIndex(h.st.todayIndex);
    final year = today.year + 1;
    // 다음 해 묶음의 첫 줄과 끝 줄(화면 위 끝 기준 오프셋)
    final top0 = _viewTop(t);
    final pos = _pos(t);
    final jan1 = StudyDateUtils.dayIndexFromDate(DateTime.utc(year, 1, 1));
    final start = StudyDateUtils.weekStartOf(jan1, h.st.weekStartDay);
    final startRow = start < jan1 ? start + 7 : start;
    // 줄 첫날이 [rowStartDay]인 줄이 화면 위 끝에 오는 오프셋
    final todayRowTop = t
        .getRect(find.byKey(ValueKey('inf_day_${h.st.todayIndex}')))
        .top;
    final todayRowStart = StudyDateUtils.weekStartOf(
      h.st.todayIndex,
      h.st.weekStartDay,
    );
    final base = pos.pixels + (todayRowTop - top0);
    double offsetFor(int rowStartDay) =>
        base + (rowStartDay - todayRowStart) / 7 * _cell;

    // 묶음 가운데쯤(10주째)이 화면 위 끝: 라벨은 화면 위 + 여백 6
    await _scrollToRow(t, offsetFor(startRow + 7 * 10));
    var lab = t.getRect(_ylab(year));
    expect(lab.top, closeTo(_viewTop(t) + 6, 0.5));

    // 묶음의 마지막 줄만 남음: 라벨 아래 끝이 묶음 끝(− 여백)에 붙어 위로 밀려남
    var weeks = 0;
    while (yearKeyOfDay(startRow + 7 * weeks) == year) {
      weeks++;
    }
    await _scrollToRow(t, offsetFor(startRow + 7 * (weeks - 1)));
    lab = t.getRect(_ylab(year));
    final box = _groupBox(t, _ylab(year));
    expect(box.bottom, closeTo(_viewTop(t) + _cell, 0.5));
    expect(lab.bottom, closeTo(box.bottom - 6, 0.5));
    expect(lab.top, lessThan(_viewTop(t)), reason: '위쪽은 화면 밖으로 밀림');
    await h.dispose();
  });

  testWidgets('주 시작 요일을 바꾸면 묶음이 바뀐다', (t) async {
    final h = await _open(t);
    final today = StudyDateUtils.dateFromDayIndex(h.st.todayIndex);
    final next = DateTime.utc(today.year, today.month + 1, 1);
    final first = StudyDateUtils.dayIndexFromDate(next);
    for (final ws in [0, 6]) {
      h.n.updateGeneralPlannerSettings(weekStartDay: ws);
      await AppHarness.settle(t);
      final rowStart = StudyDateUtils.weekStartOf(first, ws);
      final firstRow = rowStart < first ? rowStart + 7 : rowStart;
      final box = _groupBox(t, _mlab(next.year, next.month));
      expect(
        box.top,
        t.getRect(find.byKey(ValueKey('inf_day_$firstRow'))).top,
        reason: '주 시작 $ws: 그 달 첫 주 시작 요일의 줄부터',
      );
    }
    await h.dispose();
  });

  for (final unit in [PlannerUnit.day, PlannerUnit.month]) {
    testWidgets('${unit.name} 단위도 같은 규칙: 연도 세로, 묶음 하나', (t) async {
      final h = await _open(t, unit: unit);
      final today = StudyDateUtils.dateFromDayIndex(h.st.todayIndex);
      expect(_ylab(today.year), findsOneWidget);
      final digits = t.widgetList<Text>(
        find.descendant(of: _ylab(today.year), matching: find.byType(Text)),
      );
      expect([for (final d in digits) d.data], '${today.year}'.split(''));
      if (unit == .day) {
        expect(_mlab(today.year, today.month), findsOneWidget);
        final box = _groupBox(t, _mlab(today.year, today.month));
        final days = DateUtils.getDaysInMonth(today.year, today.month);
        expect(box.height, days * _cell);
      } else {
        // 월 단위: 연 칸은 2칸 폭, 그 해 12달이 한 칸
        final box = _groupBox(t, _ylab(today.year + 1));
        expect(box.width, 2 * _cell);
        expect(box.height, 12 * _cell);
      }
      await h.dispose();
    });
  }

  testWidgets('달력을 접어도 같은 규칙', (t) async {
    final h = await _open(t);
    h.n.toggleInfiniteCalendarFold();
    await AppHarness.settle(t);
    final today = StudyDateUtils.dateFromDayIndex(h.st.todayIndex);
    expect(_ylab(today.year), findsOneWidget);
    expect(_mlab(today.year, today.month), findsOneWidget);
    await h.dispose();
  });
}
