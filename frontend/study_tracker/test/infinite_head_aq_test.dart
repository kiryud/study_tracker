// issues_1208b AQ: ∞ 보기 왼쪽 위 머리 — 1줄 [1·3·7][빈칸][달력 접기],
// 2줄 열 이름, 3줄 요일. 접힘 5×3, 펼침 10×3. 가로 접힘 초기화 버튼 없음.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import 'helpers/app_harness.dart';

const _cell = 30.0;

Future<AppHarness> _open(WidgetTester t, {required bool expanded}) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(PlannerUnit.week);
  if (h.st.infiniteCalExpanded != expanded) h.n.toggleInfiniteCalendarFold();
  await AppHarness.settle(t);
  return h;
}

Rect _r(WidgetTester t, String key) => t.getRect(find.byKey(ValueKey(key)));

void _checkGrid(WidgetTester t, int cols) {
  final cells = _r(t, 'inf_lane_cells');
  final fold = _r(t, 'inf_cal_fold');
  final year = _r(t, 'inf_head_year');
  final special = _r(t, 'inf_special_head');
  final left = cells.left;
  // 머리 폭 = 열 수 × 칸
  expect(fold.right - left, closeTo(cols * _cell, 1));
  // 1·3·7은 연 열 위, 달력 접기는 특이사항 열 위
  expect(cells.left, closeTo(year.left, 0.5));
  expect(cells.bottom, closeTo(year.top, 0.5));
  expect(fold.left, closeTo(special.left, 0.5));
  expect(fold.bottom, closeTo(special.top, 0.5));
  // 2줄: 연·월·요일(dayCols)·특이사항
  final month = _r(t, 'inf_head_month');
  final weekday = _r(t, 'inf_head_weekday');
  expect(month.left, closeTo(year.right, 0.5));
  expect(weekday.left, closeTo(month.right, 0.5));
  expect(weekday.width, closeTo((cols - 3) * _cell, 1));
  expect(special.left, closeTo(weekday.right, 0.5));
  // 2·3줄: 연·월·특이사항은 1줄 아래 남은 높이를 다 쓰는 병합 칸, 요일 열만
  // 2줄 '요일' + 3줄 요일 이름(issues_1208b AW)
  final wd0 = _r(t, 'inf_wd_0');
  expect(wd0.top, closeTo(weekday.bottom, 0.5));
  expect(wd0.left, closeTo(weekday.left, 0.5));
  expect(wd0.height, closeTo(_cell, 0.5));
  for (final merged in [year, month, special]) {
    expect(merged.top, closeTo(cells.bottom, 0.5));
    expect(merged.bottom, closeTo(wd0.bottom, 0.5));
    expect(merged.height, closeTo(weekday.height + wd0.height, 0.5));
  }
}

void main() {
  testWidgets('접힘: 5×3 배치', (t) async {
    final h = await _open(t, expanded: false);
    _checkGrid(t, 5);
    expect(find.byKey(const ValueKey('inf_wd_6')), findsOneWidget);
    expect(find.byKey(const ValueKey('inf_wd_1')), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('펼침: 10×3 배치, 요일 7칸', (t) async {
    final h = await _open(t, expanded: true);
    _checkGrid(t, 10);
    for (var k = 0; k < 7; k++) {
      expect(find.byKey(ValueKey('inf_wd_$k')), findsOneWidget);
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('가로 접힘 초기화 버튼이 없고 특이사항 머리에 글자 이름이 없다', (t) async {
    final h = await _open(t, expanded: true);
    expect(find.byTooltip('가로 접힘 초기화'), findsNothing);
    final special = find.byKey(const ValueKey('inf_special_head'));
    expect(
      find.descendant(of: special, matching: find.text('특이사항')),
      findsNothing,
    );
    expect(
      find.descendant(of: special, matching: find.byType(Icon)),
      findsOneWidget,
    );
    await h.dispose();
  });

  testWidgets('달력 접기 버튼은 주 단위에서만 누를 수 있다', (t) async {
    final h = await _open(t, expanded: true);
    await t.tap(find.byKey(const ValueKey('inf_cal_fold')));
    await AppHarness.settle(t);
    expect(h.st.infiniteCalExpanded, isFalse);
    h.n.setInfiniteUnit(PlannerUnit.month);
    await AppHarness.settle(t);
    await t.tap(
      find.byKey(const ValueKey('inf_cal_fold')),
      warnIfMissed: false,
    );
    await AppHarness.settle(t);
    expect(h.st.infiniteCalExpanded, isFalse);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('주가 아닌 단위는 예전 칸·글자 그대로(버튼 자리는 빈칸)', (t) async {
    final h = await _open(t, expanded: true);
    h.n.setInfiniteUnit(PlannerUnit.day);
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('inf_head_year')), findsNothing);
    final fold = _r(t, 'inf_cal_fold');
    final special = _r(t, 'inf_special_head');
    expect(fold.left, closeTo(special.left, 0.5));
    // 특이사항 머리는 1줄 아래 남은 행을 모두 차지한다
    expect(special.top, closeTo(fold.bottom, 0.5));
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
