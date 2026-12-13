import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
  group('#2 측정 시간은 등록 여부와 상관없이 정확히 한 번', () {
    for (final register in [true, false]) {
      testWidgets(register ? '플래너에 등록' : '등록 없이 넘기기', (t) async {
        final h = await AppHarness.launch(t);
        final today = h.st.todayIndex;
        final before = totalMinutes(h.st, today, today);
        h.n.selectMainTab(.tracker);
        h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
        expect(h.st.trackerTarget?.nodeId, isNotNull, reason: '예시 대상');
        h.n.startOrTogglePauseTimer();
        h.jumpWallClock(30 * _min);
        h.n.stopActiveTimer();
        h.n.finalizeStopResult(registerToPlanner: register);
        final log = h.st.trackerLogs.last;
        expect(log.registered, register);
        expect(
          h.st.plannerRecords.where((r) => r.title == log.title),
          isEmpty,
          reason: '등록해도 플래너 기록을 복제하지 않음(1:1 공유)',
        );
        expect(totalMinutes(h.st, today, today) - before, closeTo(30, 0.01));

        // 분석 기록 둘러보기에 측정 기록이 나옴
        h.n.navigateTo(mainTab: .analysis, analysisSub: .views);
        await AppHarness.settle(t);
        final browse = find.byKey(ValueKey('browse_${log.id}'));
        // 세로 본문 스크롤(범례 ChipRow 같은 가로 스크롤 말고)
        await t.scrollUntilVisible(
          browse,
          300,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        expect(browse, findsOneWidget);
        await h.dispose();
      });
    }

    testWidgets('나중에 영역을 붙여 등록해도 시간이 그대로', (t) async {
      final h = await AppHarness.launch(t);
      final today = h.st.todayIndex;
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.setTrackerTarget(const TrackerTarget());
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(20 * _min);
      h.n.stopActiveTimer();
      h.n.finalizeStopResult(registerToPlanner: false);
      final before = totalMinutes(h.st, today, today);
      final log = h.st.trackerLogs.last;
      final node = h.st.tree.nodes.first.id;
      h.n.registerUnassignedTrackerLog(
        logId: log.id,
        target: TrackerTarget(nodeId: node),
      );
      expect(h.st.trackerLogs.last.registered, isTrue);
      expect(totalMinutes(h.st, today, today), closeTo(before, 0.01));
      await h.dispose();
    });
  });
}
