// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import 'helpers/app_harness.dart';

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

  group('자정을 넘긴 기록', () {
    /// 오늘 23:00에 시작해 2시간 잰 기록(다음 날 01:00에 끝)
    Future<(AppHarness, String)> overMidnight(WidgetTester t) async {
      final h = await AppHarness.launch(t);
      final today = h.st.todayIndex;
      h.jumpWallClock(StudyDateUtils.epochMsAt(today, 23 * 60) - h.wallNow);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(2 * 60 * _min);
      h.n.stopActiveTimer();
      h.n.finalizeStopResult(registerToPlanner: false);
      return (h, h.st.trackerLogs.last.id);
    }

    testWidgets('일 보기: 23:00–24:00과 다음 날 00:00–01:00으로 나뉨(15분으로 줄지 않음)', (
      t,
    ) async {
      final (h, _) = await overMidnight(t);
      final day = StudyDateUtils.dayIndexFromEpochMs(
        h.st.trackerLogs.last.startMs,
      );
      h.n.navigateTo(mainTab: .planner, plannerSub: .calendar);
      h.n.setCalendarViewMode(CalendarViewMode.day);
      h.n.selectCalendarDay(day);
      await AppHarness.settle(t);
      expect(find.textContaining('23:00–24:00'), findsWidgets);
      await h.dispose();
    });

    testWidgets('기록 고치기: 23:30–00:30은 다음 날 00:30까지 1시간으로 저장', (t) async {
      final (h, id) = await overMidnight(t);
      h.n.setTrackerSubTab(TrackerSubTab.log);
      await AppHarness.settle(t);
      final log = h.st.trackerLogs.firstWhere((l) => l.id == id);
      await t.tap(find.byKey(ValueKey('log_${log.id}')));
      await AppHarness.settle(t);
      await t.enterText(find.widgetWithText(TextField, '시작 (HH:MM)'), '23:30');
      await t.enterText(find.widgetWithText(TextField, '끝 (HH:MM)'), '00:30');
      await t.tap(find.text('저장'));
      await AppHarness.settle(t);
      final fixed = h.st.trackerLogs.firstWhere((l) => l.id == id);
      expect(fixed.endMs! - fixed.startMs, 60 * _min);
      expect(StudyDateUtils.formatHmFromEpochMs(fixed.startMs), '23:30');
      await h.dispose();
    });
  });
}
