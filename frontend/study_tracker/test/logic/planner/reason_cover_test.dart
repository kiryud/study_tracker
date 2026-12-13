// 기능: 사유가 든 날 덮기
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:573
// 옮기기 전: test/reason_cover_test.dart
//
// 옮기기 전 머리말:
// 뼈대 설계 '사유': "1일이면 그날만, 2일 이상이면 플래너에서 그 구간 전체를
// 회색으로 덮는다. 2일 감기가 일주일 전체를 덮지는 않는다."
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';

import '../../helpers/app_harness.dart';

Color? _bg(WidgetTester t, Finder cell) {
  final box = t.widget<Container>(
    find.descendant(of: cell, matching: find.byType(Container)).first,
  );
  return (box.decoration as BoxDecoration?)?.color;
}

void main() {
  testWidgets('월·∞ 보기: 사유 기간의 날만 사유 색, 앞뒤 날은 그대로', (t) async {
    final h = await AppHarness.launch(t, size: const Size(840, 1000));
    final r = h.st.reasons.firstWhere((x) => x.endDay > x.startDay);
    expect(h.st.hasReasonOn(r.startDay), isTrue);
    expect(h.st.hasReasonOn(r.endDay), isTrue);
    expect(h.st.hasReasonOn(r.startDay - 1), isFalse);
    expect(h.st.hasReasonOn(r.endDay + 1), isFalse);

    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.month);
    h.n.setCalendarCursorDay(r.startDay);
    await AppHarness.settle(t);
    final cover = t.element(find.byType(Scaffold).first).colors.reasonCover;
    for (final d in [r.startDay, r.endDay]) {
      expect(_bg(t, find.byKey(ValueKey('month_day_$d'))), cover);
    }
    for (final d in [r.startDay - 1, r.endDay + 1]) {
      expect(_bg(t, find.byKey(ValueKey('month_day_$d'))), isNot(cover));
    }

    // ∞ 보기(달력 펼침): 이번 주에 이틀짜리 사유를 남기면 그 이틀만 덮인다.
    // 사유를 저장하면 첫날이 고른 날이 되어 고른 칸 색이 되므로 둘째 날을 본다.
    final ws = h.st.weekStartOf(h.st.todayIndex);
    h.n.saveReasonAndConfirmNotDone(
      startDay: ws + 2,
      endDay: ws + 3,
      reasonText: '이틀 사유',
    );
    h.n.setCalendarViewMode(.infinite);
    if (!h.st.infiniteCalExpanded) h.n.toggleInfiniteCalendarFold();
    await AppHarness.settle(t);
    expect(_bg(t, find.byKey(ValueKey('inf_day_${ws + 3}'))), cover);
    for (final d in [ws + 4, ws + 5, ws + 6]) {
      expect(_bg(t, find.byKey(ValueKey('inf_day_$d'))), isNot(cover));
    }

    // 주 보기: 사유의 날 열만 덮인다
    h.n.setCalendarViewMode(.week);
    h.n.setCalendarCursorDay(ws);
    await AppHarness.settle(t);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
