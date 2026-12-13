// 기능: ∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨
// 근거: spec/decisions.md:85
// 옮기기 전: test/infinite_head_aw_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AW: ∞ 보기 왼쪽 머리 — 연·월·특이사항 열은 2·3줄 병합 칸,
// 요일 열만 '요일' + 요일 이름으로 나뉜다. 본문 월·연 라벨은 머리에 단위가
// 있으면 숫자만.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/ui/pages/planner/views/infinite_calendar_view.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  PlannerUnit unit = .week,
  bool expanded = true,
}) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  if (h.st.infiniteCalExpanded != expanded) h.n.toggleInfiniteCalendarFold();
  await AppHarness.settle(t);
  return h;
}

Iterable<String> _textsUnder(WidgetTester t, Finder of) => t
    .widgetList<Text>(find.descendant(of: of, matching: find.byType(Text)))
    .map((w) => w.data ?? '');

void main() {
  testWidgets('주 단위 본문 월 라벨에는 "월"이 없다(숫자만), 연도는 네 자리 세로', (t) async {
    final h = await _open(t);
    final labels = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('inf_mlab_'),
    );
    expect(labels, findsWidgets);
    for (final e in labels.evaluate()) {
      final texts = _textsUnder(t, find.byWidget(e.widget));
      expect(texts, isNotEmpty);
      for (final s in texts) {
        expect(s.contains('월'), isFalse, reason: s);
        expect(int.tryParse(s), isNotNull, reason: s);
      }
    }
    final year = StudyDateUtils.dateFromDayIndex(h.st.todayIndex).year;
    expect(
      _textsUnder(t, find.byKey(ValueKey('inf_ylab_$year'))),
      '$year'.split(''),
    );
    await h.dispose();
  });

  testWidgets('월·연 단위 본문 칸도 머리에 단위가 있으므로 숫자만', (t) async {
    final h = await _open(t, unit: .month);
    final view = find.byType(InfiniteCalendarView);
    final today = StudyDateUtils.dateFromDayIndex(h.st.todayIndex);
    expect(
      find.descendant(of: view, matching: find.text('${today.month}')),
      findsWidgets,
    );
    expect(
      find.descendant(of: view, matching: find.text('${today.month}월')),
      findsNothing,
    );
    h.n.setInfiniteUnit(PlannerUnit.year);
    await AppHarness.settle(t);
    expect(
      find.descendant(of: view, matching: find.text('${today.year}')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: view, matching: find.text('${today.year}년')),
      findsNothing,
    );
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
