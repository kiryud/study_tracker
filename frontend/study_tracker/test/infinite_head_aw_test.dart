// issues_1208b AW: ∞ 보기 왼쪽 머리 — 연·월·특이사항 열은 2·3줄 병합 칸,
// 요일 열만 '요일' + 요일 이름으로 나뉜다. 본문 월·연 라벨은 머리에 단위가
// 있으면 숫자만.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/ui/pages/planner/views/infinite_calendar_view.dart';

import 'helpers/app_harness.dart';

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

/// 머리 칸 상자(격자선을 그리는 Container)의 아래 선
BorderSide _bottomLine(WidgetTester t, String key) {
  final box = t.widget<Container>(
    find
        .descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Container),
          matchRoot: true,
        )
        .first,
  );
  final border = (box.decoration! as BoxDecoration).border! as Border;
  return border.bottom;
}

void main() {
  for (final expanded in [false, true]) {
    final name = expanded ? '펼침 10×3' : '접힘 5×3';
    testWidgets('$name: 연·월·특이사항 머리는 2·3줄을 하나로 병합한 칸', (t) async {
      final h = await _open(t, expanded: expanded);
      final row1 = t.getRect(find.byKey(const ValueKey('inf_lane_cells')));
      final weekday = t.getRect(find.byKey(const ValueKey('inf_head_weekday')));
      final wd0 = t.getRect(find.byKey(const ValueKey('inf_wd_0')));
      for (final key in [
        'inf_head_year',
        'inf_head_month',
        'inf_special_head',
      ]) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: '$key 칸 하나');
        final r = t.getRect(find.byKey(ValueKey(key)));
        expect(r.top, closeTo(row1.bottom, 0.5), reason: '$key 1줄 바로 아래부터');
        expect(r.bottom, closeTo(wd0.bottom, 0.5), reason: '$key 3줄 끝까지');
        // 2·3줄 사이 격자선이 없다(칸 하나이고, 칸 아래 선도 머리 아래 선이 맡음)
        expect(_bottomLine(t, key).style, BorderStyle.none, reason: key);
      }
      // 글자·아이콘은 병합 칸 가운데
      for (final (key, text) in [
        ('inf_head_year', '연'),
        ('inf_head_month', '월'),
      ]) {
        final r = t.getRect(find.byKey(ValueKey(key)));
        final c = t.getCenter(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.text(text),
          ),
        );
        expect(c.dy, closeTo(r.center.dy, 0.5));
        expect(c.dx, closeTo(r.center.dx, 0.5));
      }
      final special = find.byKey(const ValueKey('inf_special_head'));
      expect(
        t
            .getCenter(
              find.descendant(of: special, matching: find.byType(Icon)),
            )
            .dy,
        closeTo(t.getRect(special).center.dy, 1),
      );
      // 요일 열만 2줄 '요일' + 3줄 요일 이름
      expect(weekday.top, closeTo(row1.bottom, 0.5));
      expect(wd0.top, closeTo(weekday.bottom, 0.5));
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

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
