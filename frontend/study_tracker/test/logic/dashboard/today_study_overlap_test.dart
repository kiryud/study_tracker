// 기능: '오늘 공부 시간': 겹치는 기록, 일주일 기록 범례
// 근거: 근거 못 찾음
// 옮기기 전: test/study_time_union_aa_test.dart
//
// 옮기기 전 머리말:
// issues_1208 AA: 대시보드 '오늘 공부 시간'은 겹치는 기록을 한 번만 세고,
// '일주일 기록' 범례는 좁으면 항목 사이에서 줄을 나눠 모두 보인다.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/day_window.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/test_data.dart';

void main() {
  testWidgets('겹치는 기록 둘: 오늘 공부 시간은 겹친 시간을 한 번만', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.setDashboardWidgets(const ['study', 'week']);
    final today = h.st.todayIndex;
    final lane = h.st.lanes.first.id;
    final before = totalMinutes(h.st, today, today);
    for (final (a, b) in [('06:00', '08:00'), ('07:00', '09:00')]) {
      h.n.addPlannerRecordFromInput(
        day: today,
        laneId: lane,
        title: 'AA 겹침',
        at: clockRange(h.st, today, a, b),
      );
    }
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);
    final mins = totalMinutes(h.st, today, today, null, true).floor();
    expect(mins - before, lessThanOrEqualTo(180), reason: '06–09시는 3시간');
    final w = DayWindow.of(h.st, today);
    expect(mins, lessThanOrEqualTo((w.toMs - w.fromMs) ~/ 60000));
    expect(
      find.byWidgetPredicate(
        (x) =>
            x is RichText &&
            x.text.toPlainText() == '${mins ~/ 60}시간 ${mins % 60}분',
      ),
      findsOneWidget,
    );
    await h.dispose();
  });

  for (final width in [320.0, 600.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('${width.toInt()} 배율 $scale: 일주일 기록 범례 항목이 모두 보인다', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await AppHarness.launch(t, size: Size(width, 900));
        h.n.setDashboardWidgets(const ['week']);
        h.n.selectMainTab(.dash);
        await AppHarness.settle(t);
        final legend = find.byKey(const ValueKey('bar_legend'));
        expect(legend, findsOneWidget);
        final box = t.getRect(legend);
        final view = t.getRect(
          find.ancestor(of: legend, matching: find.byType(Scrollable)).first,
        );
        final texts = find.descendant(of: legend, matching: find.byType(Text));
        expect(texts, findsWidgets);
        for (final e in texts.evaluate()) {
          // 항목 글자는 잘리지 않고(말줄임 없음) 범례 폭 안에
          final p = t.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byElementPredicate((x) => x == e),
              matching: find.byType(RichText),
            ),
          );
          expect(
            p.didExceedMaxLines,
            isFalse,
            reason: '${(e.widget as Text).data}',
          );
          expect(
            t.getRect(find.byElementPredicate((x) => x == e)).right,
            lessThanOrEqualTo(box.right + 0.5),
          );
        }
        // 칸이 모자라면 막대가 먼저 줄고 범례는 밀어서 끝까지 본다
        if (box.height > view.height + 0.5) {
          final chart = t.getRect(find.byKey(const ValueKey('bar_chart_area')));
          expect(chart.height, 0);
          final lastText = texts.last;
          final pos = t
              .state<ScrollableState>(
                find
                    .ancestor(of: legend, matching: find.byType(Scrollable))
                    .first,
              )
              .position;
          expect(pos.maxScrollExtent, greaterThan(0));
          pos.jumpTo(pos.maxScrollExtent);
          await AppHarness.settle(t);
          expect(
            t.getRect(lastText).bottom,
            lessThanOrEqualTo(view.bottom + 0.5),
          );
        }
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
