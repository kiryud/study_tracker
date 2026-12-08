// issues_1208 F: 주·일·월·간트 다시 그리기
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/planner/views/calendar_card.dart';

import 'helpers/app_harness.dart';

const _sizes = [
  Size(360, 780),
  Size(700, 1000),
  Size(1280, 800),
  Size(844, 390),
];

Future<AppHarness> _open(
  WidgetTester t,
  CalendarViewMode mode, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.calendar);
  h.n.setCalendarViewMode(mode);
  h.n.setCalendarCursorDay(h.st.todayIndex);
  await AppHarness.settle(t);
  return h;
}

/// 오늘 10:00–11:00 계획(기간 계획, 시각 있음)과 같은 시각 기록, 시각 없는 계획
({String timed, String untimed, String rec}) _seed(AppHarness h) {
  final lane = h.st.lanes.first.id;
  final today = h.st.todayIndex;
  h.n.addPlanFromInput(
    laneId: lane,
    kind: '투두',
    title: 'F 시각 계획',
    startDay: today - 1,
    endDay: today + 1,
    timeOfDay: (s: 10 * 60, e: 11 * 60),
  );
  final timed = h.st.bars.last.id;
  h.n.addPlanFromInput(
    laneId: lane,
    kind: '해야 하는 것',
    title: 'F 종일 계획',
    startDay: today,
    endDay: today,
  );
  final untimed = h.st.bars.last.id;
  h.n.addPlannerRecordFromInput(
    day: today,
    laneId: lane,
    barId: timed,
    title: 'F 이은 기록',
    isUntimedDid: false,
    startHhMm: '10:00',
    endHhMm: '10:30',
  );
  return (timed: timed, untimed: untimed, rec: h.st.plannerRecords.last.id);
}

void main() {
  group('F-1 주 보기', () {
    testWidgets('시각 있는 계획은 기간의 날마다 카드, 시각 없는 계획은 종일 줄', (t) async {
      final h = await _open(t, .week);
      final ids = _seed(h);
      await AppHarness.settle(t);
      final today = h.st.todayIndex;
      for (final d in [today - 1, today, today + 1]) {
        if (h.st.weekStartOf(d) != h.st.weekStartOf(today)) continue;
        expect(find.byKey(ValueKey('card_${ids.timed}_$d')), findsOneWidget);
      }
      // 주 보기 종일 칸은 두 줄(넘치면 '+N'): 칩이나 '+N' 중 하나
      expect(
        find
                .byKey(ValueKey('allday_${ids.untimed}_$today'))
                .evaluate()
                .isNotEmpty ||
            find.byKey(ValueKey('allday_more_$today')).evaluate().isNotEmpty,
        isTrue,
      );
      expect(find.byKey(const ValueKey('now_badge')), findsOneWidget);
      // 일 보기 종일 줄은 한 줄 칩(모두)
      h.n.setCalendarViewMode(.day);
      await AppHarness.settle(t);
      expect(
        find.byKey(
          ValueKey('allday_${ids.untimed}_$today'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('now_line')), findsOneWidget);
      await h.dispose();
    });

    testWidgets('나란히: 계획 왼쪽 반 · 기록 오른쪽 반 / 겹쳐: 겹치는 둘이 나란히', (t) async {
      final h = await _open(t, .day);
      final ids = _seed(h);
      await AppHarness.settle(t);
      final today = h.st.todayIndex;
      final plan = find.byKey(ValueKey('card_${ids.timed}_$today'));
      final rec = find.byKey(ValueKey('card_${ids.rec}_$today'));
      expect(h.st.calendarOverlay, isFalse);
      final p0 = t.getRect(plan), r0 = t.getRect(rec);
      expect(p0.right, lessThanOrEqualTo(r0.left + 0.5), reason: '계획 | 기록');

      await t.tap(find.byKey(const ValueKey('cal_layout')));
      await AppHarness.settle(t);
      expect(h.st.calendarOverlay, isTrue);
      final p1 = t.getRect(plan), r1 = t.getRect(rec);
      expect(p1.overlaps(r1), isFalse, reason: '겹치는 시각은 나란히');
      expect(
        t
            .widget<CalendarCard>(
              find.descendant(of: plan, matching: find.byType(CalendarCard)),
            )
            .isPlan,
        isTrue,
      );
      await h.dispose();
    });

    testWidgets('보기 토글: 계획만·기록만, 둘 다 끌 수 없음, 다시 열어도 그대로', (t) async {
      var h = await _open(t, .day);
      final ids = _seed(h);
      await AppHarness.settle(t);
      final today = h.st.todayIndex;
      final plan = find.byKey(ValueKey('card_${ids.timed}_$today'));
      final rec = find.byKey(ValueKey('card_${ids.rec}_$today'));

      await t.tap(find.byKey(const ValueKey('cal_show_plans')));
      await AppHarness.settle(t);
      expect(h.st.calendarShow, CalendarShow.records);
      expect(plan, findsNothing);
      expect(rec, findsOneWidget);
      // 기록만 볼 때 겹쳐 보기 버튼은 꺼짐
      final layout = t.widget<IconButton>(
        find.byKey(const ValueKey('cal_layout')),
      );
      expect(layout.onPressed, isNull);
      // 남은 하나를 끄려 해도 그대로
      await t.tap(find.byKey(const ValueKey('cal_show_records')));
      await AppHarness.settle(t);
      expect(h.st.calendarShow, CalendarShow.records);

      h = await h.relaunch();
      expect(h.st.calendarShow, CalendarShow.records, reason: '저장됨');
      h.n.setCalendarShow(CalendarShow.plans);
      h.n.selectMainTab(.planner);
      h.n.setPlannerSubTab(.calendar);
      h.n.setCalendarViewMode(.day);
      h.n.setCalendarCursorDay(today);
      await AppHarness.settle(t);
      expect(plan, findsOneWidget);
      expect(rec, findsNothing);
      await h.dispose();
    });
  });

  group('F-3 월 보기', () {
    testWidgets('이은 기록은 계획 칩에 체크, 계획 없는 기록은 따로 칩', (t) async {
      final h = await _open(t, .month);
      final ids = _seed(h);
      final lane = h.st.lanes.first.id;
      final today = h.st.todayIndex;
      h.n.addPlannerRecordFromInput(
        day: today,
        laneId: lane,
        title: 'F 따로 기록',
        isUntimedDid: true,
      );
      final solo = h.st.plannerRecords.last.id;
      await AppHarness.settle(t);
      final cell = find.byKey(ValueKey('month_day_$today'));
      final planChip = find.byKey(ValueKey('month_chip_${ids.timed}_$today'));
      final more = find.byKey(ValueKey('month_more_$today'));
      // 칸이 작으면 '+N'에 숨을 수 있다: 보이면 확인
      if (planChip.evaluate().isNotEmpty) {
        expect(
          find.descendant(
            of: planChip,
            matching: find.byKey(const ValueKey('chip_recorded')),
          ),
          findsOneWidget,
        );
      } else {
        expect(more, findsOneWidget);
      }
      expect(
        find.byKey(ValueKey('month_chip_${ids.rec}_$today')),
        findsNothing,
        reason: '이은 기록은 따로 칩이 없다',
      );
      expect(
        find
                .descendant(
                  of: cell,
                  matching: find.byKey(ValueKey('month_chip_${solo}_$today')),
                )
                .evaluate()
                .isNotEmpty ||
            more.evaluate().isNotEmpty,
        isTrue,
      );
      await h.dispose();
    });

    testWidgets('넘치면 +N, 누르면 그날 일 보기', (t) async {
      final h = await _open(t, .month, size: const Size(390, 844));
      final lane = h.st.lanes.first.id;
      final today = h.st.todayIndex;
      for (var i = 0; i < 8; i++) {
        h.n.addPlannerRecordFromInput(
          day: today,
          laneId: lane,
          title: '기록 $i',
          isUntimedDid: true,
        );
      }
      await AppHarness.settle(t);
      final more = find.byKey(ValueKey('month_more_$today'));
      expect(more, findsOneWidget);
      await t.tap(more);
      await AppHarness.settle(t);
      expect(h.st.calendarViewMode, CalendarViewMode.day);
      expect(h.st.calendarCursorDay, today);
      await h.dispose();
    });
  });

  group('F-4 간트', () {
    testWidgets('처음은 영역 줄만, 펼치면 하위, 접힘 상태는 저장', (t) async {
      var h = await _open(t, .gantt);
      final roots = h.st.tree.roots;
      expect(roots, isNotEmpty);
      for (final r in roots) {
        expect(find.byKey(ValueKey('gantt_name_${r.id}')), findsOneWidget);
      }
      final root = roots.firstWhere((r) => h.st.tree.kidsOf(r.id).isNotEmpty);
      final kid = h.st.tree.kidsOf(root.id).first;
      expect(find.byKey(ValueKey('gantt_name_${kid.id}')), findsNothing);
      await t.tap(find.byKey(ValueKey('gantt_toggle_${root.id}')));
      await AppHarness.settle(t);
      expect(find.byKey(ValueKey('gantt_name_${kid.id}')), findsOneWidget);

      h = await h.relaunch();
      expect(h.st.ganttOpen, contains(root.id));
      await h.dispose();
    });

    testWidgets('보기 토글: 기록만이면 계획 막대가 없다', (t) async {
      final h = await _open(t, .gantt);
      _seed(h);
      await AppHarness.settle(t);
      bool barShown() => find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('gantt_bar_'),
          )
          .evaluate()
          .isNotEmpty;
      expect(barShown(), isTrue);
      h.n.setCalendarShow(CalendarShow.records);
      await AppHarness.settle(t);
      expect(barShown(), isFalse);
      await h.dispose();
    });
  });

  group('F-5 크기마다 같은 구조, 오류 없음', () {
    for (final size in _sizes) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()} 배율 $scale', (
          t,
        ) async {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await _open(t, .week, size: size);
          _seed(h);
          for (final mode in [
            CalendarViewMode.month,
            CalendarViewMode.week,
            CalendarViewMode.day,
            CalendarViewMode.gantt,
          ]) {
            for (final overlay in [false, true]) {
              h.n.setCalendarViewMode(mode);
              h.n.setCalendarOverlay(overlay);
              await AppHarness.settle(t);
              expect(t.takeException(), isNull, reason: '$mode $overlay');
              expect(
                find.byKey(const ValueKey('cal_period_row')),
                findsOneWidget,
              );
            }
          }
          await h.dispose();
        });
      }
    }
  });
}
