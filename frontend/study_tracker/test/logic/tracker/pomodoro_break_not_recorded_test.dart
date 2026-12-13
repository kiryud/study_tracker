import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
  group('#3 포모도로 사이클의 휴식은 기록하지 않음', () {
    testWidgets('집중 25 → 휴식 5 → 집중 2분에 멈춤: 구간 두 개, 합 27분', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.pomo);
      h.n.setPomoBreak(true);
      h.n.startOrTogglePauseTimer();
      final run = h.st.activeRun!;
      final focus = run.focusMin! * _min;
      final cycle = focus + run.breakMin! * _min;
      final start = run.startMs;
      h.jumpWallClock(cycle + 2 * _min);
      h.n.stopActiveTimer();
      final res = h.st.pendingStopResult!;
      expect(
        [for (final s in res.segments) (s.startMs - start, s.endMs - start)],
        [(0, focus), (cycle, cycle + 2 * _min)],
      );
      expect(res.totalSeconds, (focus + 2 * _min) / 1000);
      h.n.finalizeStopResult(registerToPlanner: false);
      final logs = h.st.trackerLogs.where((l) => l.sessionId == run.sessionId);
      expect(logs.length, 2, reason: '휴식은 빈 구간으로 드러남');
      await h.dispose();
    });

    testWidgets('휴식 중에 일시정지해도 휴식은 빠짐', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.pomo);
      h.n.setPomoBreak(true);
      h.n.startOrTogglePauseTimer();
      final run = h.st.activeRun!;
      final focus = run.focusMin! * _min;
      final start = run.startMs;
      h.jumpWallClock(focus + 1 * _min); // 휴식 1분째
      h.n.startOrTogglePauseTimer(); // 일시정지
      expect(
        [
          for (final s in h.st.activeRun!.segments)
            (s.startMs - start, s.endMs - start),
        ],
        [(0, focus)],
      );
      await h.dispose();
    });

    testWidgets('휴식 끔은 휴식이 없어 구간 하나', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.pomo);
      h.n.setPomoBreak(false);
      h.n.startOrTogglePauseTimer();
      final start = h.st.activeRun!.startMs;
      h.jumpWallClock(40 * _min);
      h.n.stopActiveTimer();
      expect(
        [
          for (final s in h.st.pendingStopResult!.segments)
            (s.startMs - start, s.endMs - start),
        ],
        [(0, 40 * _min)],
      );
      await h.dispose();
    });
  });
}
