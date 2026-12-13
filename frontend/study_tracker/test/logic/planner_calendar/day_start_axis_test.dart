// 기능: 주·일 보기: 세로축은 하루 시작 시각부터
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:681
// 옮기기 전: test/calendar_day_start_test.dart
//
// 옮기기 전 머리말:
// issues_1208 H-2: 주·일 보기 세로축이 하루 시작 시각부터
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/day_window.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/test_data.dart';

const _title = 'H2 새벽 기록';

Future<AppHarness> _open(
  WidgetTester t,
  CalendarViewMode mode,
  String dayStart,
) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.updateGeneralPlannerSettings(dayStartTime: dayStart);
  // 바꾼 다음 날로: 그날의 새벽은 새 하루 시작 시각을 따른다(바꾸기 전 순간은
  // 예전 값)
  h.jumpWallClock(24 * 3600 * 1000);
  h.n.refreshClock();
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(mode);
  h.n.setCalendarCursorDay(h.st.todayIndex);
  await AppHarness.settle(t);
  return h;
}

/// 지금이 오늘 하루 창에서 놓인 자리(분)
double _offsetMin(AppHarness h) =>
    DayWindow.of(h.st, h.st.todayIndex).offsetOfEpoch(h.st.nowEpochMs)!;

void main() {
  for (final mode in [CalendarViewMode.day, CalendarViewMode.week]) {
    for (final ds in ['04:00', '00:00']) {
      testWidgets('${mode.name} · 하루 시작 $ds: 01–02시 기록 자리와 지금 선', (t) async {
        final h = await _open(t, mode, ds);
        final today = h.st.todayIndex;
        h.n.addPlannerRecordFromInput(
          day: today,
          laneId: h.st.lanes.first.id,
          title: _title,
          at: clockRange(h.st, today, '01:00', '02:00'),
        );
        await AppHarness.settle(t);
        final w = DayWindow.of(h.st, today);
        final now = _offsetMin(h);
        final rec = w.offsetOfClock(60);
        final lineY = t.getTopLeft(find.byKey(const ValueKey('now_line'))).dy;
        // 기록 카드 제목은 노드 이름(issues_1208 Z)
        final recId = h.st.plannerRecords.last.id;
        final recY = t
            .getTopLeft(
              find.descendant(
                of: find.byKey(ValueKey('card_${recId}_$today')),
                matching: find.text(h.st.nodeLabel(h.st.lanes.first.id)),
              ),
            )
            .dy;
        // 블록 글자는 블록 위에서 2px 안쪽
        final hourH = (recY - 2 - lineY) / ((rec - now) / 60);
        expect(hourH, inInclusiveRange(38, 56), reason: '한 시간 높이');
        if (ds == '04:00') {
          expect(recY, greaterThan(lineY), reason: '자정 뒤 기록은 하루 아래쪽');
          expect(rec, 21 * 60);
        } else {
          expect(recY, lessThan(lineY));
        }
        await h.dispose();
      });
    }
  }

  testWidgets('끌어 만들기: 하루 시작 04:00이면 맨 아래 칸이 03:30–04:00', (t) async {
    final h = await _open(t, .day, '04:00');
    h.n.navigateTo(mainTab: .planner, plannerMode: .recordAdd);
    await AppHarness.settle(t);
    // 세로 스크롤을 끝까지
    final scroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    final pos = t.state<ScrollableState>(scroll.last).position;
    pos.jumpTo(pos.maxScrollExtent);
    await t.pump();
    final view = t.getRect(scroll.last);
    // 오늘 칸 오른쪽(기록) 반쪽, 맨 아래 칸 안쪽
    final p = Offset(view.left + view.width * 0.8, view.bottom - 40);
    await t.dragFrom(p, const Offset(0, 32));
    await AppHarness.settle(t);
    final texts = [
      for (final e in find.byType(EditableText).evaluate())
        (e.widget as EditableText).controller.text,
    ];
    // 마지막 30분 칸: 하루 끝은 다음 하루 시작 시각(04:00)
    expect(texts, containsAllInOrder(['03:30', '04:00']));
    await h.dispose();
  });
}
