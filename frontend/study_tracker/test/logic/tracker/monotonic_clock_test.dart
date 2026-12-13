// 기능: 측정: 기기 시각을 바꿔도 경과는 그대로
// 근거: 근거 못 찾음
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

Future<AppHarness> _stopwatchRunning(WidgetTester t) async {
  final h = await AppHarness.launch(t);
  h.n.selectMainTab(.tracker);
  h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
  h.n.startOrTogglePauseTimer();
  return h;
}

void main() {
  group('단조 시계: 기기 시각을 바꿔도 경과는 그대로', () {
    testWidgets('측정 중 기기 시각을 1시간 뒤로: 15분은 15분, 끝은 지금 벽시계', (t) async {
      final h = await _stopwatchRunning(t);
      final start = h.st.activeRun!.startMs;
      await h.advance(5 * _min);
      h.setDeviceTimeBy(-60 * _min);
      await h.advance(10 * _min);
      expect(
        h.st.activeRun!.elapsedSecondsAt(h.st.nowEpochMs),
        closeTo(15 * 60, 1),
      );
      h.n.stopActiveTimer();
      final res = h.st.pendingStopResult!;
      expect(res.totalSeconds, closeTo(15 * 60, 1));
      expect(res.endMs, h.wallNow);
      expect(res.startMs, h.wallNow - 15 * _min);
      expect(res.segments.single.startMs, start - 60 * _min);
      await h.dispose();
    });

    testWidgets('일시정지 중 시각을 뒤로 돌려도 쉰 시간이 음수가 되지 않음', (t) async {
      final h = await _stopwatchRunning(t);
      await h.advance(5 * _min);
      h.n.startOrTogglePauseTimer();
      h.setDeviceTimeBy(-60 * _min);
      await h.advance(2 * _min);
      h.n.startOrTogglePauseTimer();
      await h.advance(1 * _min);
      h.n.stopActiveTimer();
      expect(h.st.pendingStopResult!.totalSeconds, closeTo(6 * 60, 1));
      await h.dispose();
    });
  });
}
