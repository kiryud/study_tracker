import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
  group('#5 결과 창은 저장되고 다시 열면 다시 뜸', () {
    testWidgets('시험이 끝나 결과 창이 뜬 채 앱이 꺼짐 → 다시 열면 결과 창, 저장하면 기록', (t) async {
      var h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.exam);
      final tpl = h.st.examTemplates.firstWhere(
        (x) => x.testOnlyItems.length >= 3,
      );
      h.n.startExam(tpl);
      final start = h.wallNow;
      final total = tpl.items.fold<int>(0, (a, i) => a + i.durationMs);
      h.jumpWallClock(total);
      h.n.refreshClock();
      expect(h.st.pendingStopResult, isNotNull);
      await AppHarness.settle(t);

      h = await h.relaunch();
      final res = h.st.pendingStopResult;
      expect(res, isNotNull, reason: '결과 창이 저장돼 있어야 함');
      expect(res!.isExam, isTrue);
      expect(
        res.examOutcomes!.where((o) => o.usedSeconds != null).length,
        tpl.testOnlyItems.length,
      );
      expect(h.st.mainTab, MainNavTab.tracker);
      expect(h.st.trackerSubTab, TrackerSubTab.exam);
      expect(find.byKey(const ValueKey('stop_result_dialog')), findsOneWidget);

      h.n.finalizeStopResult(registerToPlanner: false);
      final logs = h.st.trackerLogs.where(
        (l) => l.isExam && l.startMs >= start,
      );
      expect(logs.length, tpl.testOnlyItems.length);
      await h.dispose();
    });

    testWidgets('일반 측정 결과 창(구간·구간 이름 포함)도 다시 열면 그대로', (t) async {
      var h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(3 * _min);
      h.n.recordStopwatchLap();
      h.n.renameStopwatchLap(0, '개념 정리');
      h.jumpWallClock(2 * _min);
      h.n.stopActiveTimer();
      final saved = h.st.pendingStopResult!;
      await AppHarness.settle(t);

      h = await h.relaunch();
      final back = h.st.pendingStopResult!;
      expect(back.toJson(), saved.toJson());
      expect(back.laps.single.name, '개념 정리');
      expect(h.st.trackerSubTab, TrackerSubTab.stopwatch);
      expect(find.byKey(const ValueKey('stop_result_dialog')), findsOneWidget);
      await h.dispose();
    });
  });
}
