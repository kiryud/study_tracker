// 기능: 측정: 앱이 죽은 뒤 다시 열 때 복구
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:689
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
  group('앱이 죽으면 다시 열 때 기록을 고치게 물어봄', () {
    for (final reboot in [false, true]) {
      testWidgets(reboot ? '기기를 다시 켠 뒤 열기' : '앱이 죽고 3시간 뒤 열기', (t) async {
        var h = await _stopwatchRunning(t);
        final start = h.st.activeRun!.startMs;
        await h.advance(10 * _min);
        await AppHarness.settle(t);
        h.jumpWallClock(3 * 60 * _min);
        if (reboot) h.reboot();
        h = await h.relaunch();

        expect(h.st.activeRun, isNull, reason: '240시간 측정으로 이어지지 않음');
        final log = h.st.trackerLogs.firstWhere(
          (l) => l.crashed && l.startMs >= start,
        );
        expect(log.startMs, start);
        expect(log.endMs, isNull);
        expect(log.lastAliveMs! - start, closeTo(10 * _min, 31 * _sec));
        expect(log.registered, isFalse);
        // 열자마자 기록 고치기 창, 끝 칸은 마지막으로 살아 있던 시각
        expect(find.text('기록 고치기'), findsOneWidget);
        await t.tap(find.text('저장'));
        await AppHarness.settle(t);
        final fixed = h.st.trackerLogs.firstWhere((l) => l.id == log.id);
        expect(fixed.crashed, isFalse);
        expect(fixed.endMs, isNotNull);
        expect(h.st.mainTab, MainNavTab.dash, reason: '닫으면 대시보드');
        await h.dispose();
      });
    }

    testWidgets('일시정지한 측정은 그대로 이어짐', (t) async {
      var h = await _stopwatchRunning(t);
      final start = h.st.activeRun!.startMs;
      await h.advance(5 * _min);
      h.n.startOrTogglePauseTimer();
      await AppHarness.settle(t);
      h.jumpWallClock(60 * _min);
      h = await h.relaunch();
      expect(h.st.activeRun?.paused, isTrue);
      expect(
        h.st.trackerLogs.where((l) => l.crashed && l.startMs >= start),
        isEmpty,
      );
      await h.dispose();
    });

    testWidgets('시험 중 앱이 죽음: 지금 과목이 앱이 죽은 기록', (t) async {
      var h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.exam);
      final tpl = h.st.examTemplates.first;
      h.n.startExam(tpl);
      final start = h.st.activeExamRun!.overallStartMs;
      await h.advance(3 * _min);
      await AppHarness.settle(t);
      h.jumpWallClock(5 * 60 * _min);
      h = await h.relaunch();
      expect(h.st.activeExamRun, isNull);
      final log = h.st.trackerLogs.firstWhere(
        (l) => l.crashed && l.startMs >= start,
      );
      expect(log.isExam, isTrue);
      expect(log.startMs, start);
      expect(log.lastAliveMs! - start, closeTo(3 * _min, 31 * _sec));
      await h.dispose();
    });
  });
}
