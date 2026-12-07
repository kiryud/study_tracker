// 감사(spec/audit_gemini_1207.md) 1단계: 시간·측정 기록 P0 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import 'helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
  group('#1 쉬는 동안에도 앱 시계는 실제 시계대로', () {
    testWidgets('측정 없이 2분 켜 두면 지금이 2분 흐름', (t) async {
      final h = await AppHarness.launch(t);
      final before = h.st.nowEpochMs;
      await h.advance(2 * _min);
      expect(h.wallNow - before, 2 * _min);
      // 쉬는 동안은 자주 다시 그리지 않아도 되지만, 30초보다 뒤처지면 안 됨
      expect(h.wallNow - h.st.nowEpochMs, lessThan(30 * _sec));
      await h.dispose();
    });

    testWidgets('켜 두고 12분 뒤 시작하면 시작 시각이 지금', (t) async {
      final h = await AppHarness.launch(t);
      await h.advance(12 * _min);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.startOrTogglePauseTimer();
      expect(h.st.activeRun!.startMs, h.wallNow);
      await h.dispose();
    });

    testWidgets('10분 일시정지 뒤 다시 시작: 쉰 10분은 측정에서 빠짐', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.startOrTogglePauseTimer();
      await h.advance(5 * _min);
      h.n.startOrTogglePauseTimer(); // 일시정지
      await h.advance(10 * _min);
      h.n.startOrTogglePauseTimer(); // 다시
      await h.advance(1 * _min);
      final run = h.st.activeRun!;
      expect(run.elapsedSecondsAt(h.wallNow), closeTo(6 * 60, 1));
      await h.dispose();
    });
  });
}
