// 감사(spec/audit_gemini_1207.md) 1단계: 시간·측정 기록 P0 재현 테스트
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/domain_models.dart';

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

  group('#4 시험 과목마다 실제 시작 시각', () {
    testWidgets('끝까지 치른 시험: 과목 기록이 단계 시작 시각에, 세션 머리는 전체 범위', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.exam);
      final tpl = h.st.examTemplates.firstWhere(
        (x) => x.testOnlyItems.length >= 3,
      );
      h.n.startExam(tpl);
      final start = h.st.activeExamRun!.overallStartMs;
      // 과목이 시작하는 시각(쉬는 시간 포함 누적)
      final expectedStarts = <int>[];
      var at = start;
      for (final it in tpl.items) {
        if (it.isTest) expectedStarts.add(at);
        at += it.durationMs;
      }
      h.jumpWallClock(at - start);
      h.n.refreshClock();
      h.n.finalizeStopResult(registerToPlanner: false);
      final logs =
          h.st.trackerLogs.where((l) => l.isExam && l.startMs >= start).toList()
            ..sort((a, b) => a.startMs.compareTo(b.startMs));
      expect([for (final l in logs) l.startMs], expectedStarts);
      // 기록 화면: 세션 머리 줄이 첫 과목 시작 ~ 마지막 과목 끝
      h.n.setTrackerSubTab(TrackerSubTab.log);
      await AppHarness.settle(t);
      final head =
          '${StudyDateUtils.formatHmFromEpochMs(logs.first.startMs)}~'
          '${StudyDateUtils.formatHmFromEpochMs(logs.map((l) => l.endMs!).reduce(math.max))}';
      expect(find.textContaining(head), findsOneWidget);
      await h.dispose();
    });
  });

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
