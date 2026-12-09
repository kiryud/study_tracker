// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/domain_models.dart';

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
    Future<(AppHarness, String)> overMidnight(
      WidgetTester t, {
      String? dayStart,
    }) async {
      final h = await AppHarness.launch(t);
      if (dayStart != null) {
        h.n.updateGeneralPlannerSettings(dayStartTime: dayStart);
      }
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

    // issues_1208 H-2: 일 보기 하루는 하루 시작 시각부터 다음 날 같은 시각까지
    testWidgets('일 보기, 하루 시작 00:00: 23:00–24:00과 다음 날 00:00–01:00으로 나뉨', (
      t,
    ) async {
      final (h, _) = await overMidnight(t, dayStart: '00:00');
      final day = h.st.dayOf(h.st.trackerLogs.last.startMs);
      h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
      h.n.setCalendarViewMode(CalendarViewMode.day);
      h.n.setCalendarCursorDay(day);
      await AppHarness.settle(t);
      expect(find.textContaining('23:00–24:00'), findsWidgets);
      h.n.setCalendarCursorDay(day + 1);
      await AppHarness.settle(t);
      expect(find.textContaining('00:00–01:00'), findsWidgets);
      await h.dispose();
    });

    testWidgets('일 보기, 하루 시작 04:00: 23:00–01:00 한 덩어리(같은 하루 아래쪽)', (t) async {
      final (h, _) = await overMidnight(t, dayStart: '04:00');
      final day = h.st.dayOf(h.st.trackerLogs.last.startMs);
      h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
      h.n.setCalendarViewMode(CalendarViewMode.day);
      h.n.setCalendarCursorDay(day);
      await AppHarness.settle(t);
      expect(find.textContaining('23:00–01:00'), findsWidgets);
      await h.dispose();
    });

    testWidgets('기록 고치기: 23:30–다음 날 00:30은 1시간으로 저장', (t) async {
      final (h, id) = await overMidnight(t);
      h.n.setTrackerSubTab(TrackerSubTab.log);
      await AppHarness.settle(t);
      final log = h.st.trackerLogs.firstWhere((l) => l.id == id);
      await t.tap(find.byKey(ValueKey('log_${log.id}')));
      await AppHarness.settle(t);
      // 끝 날짜는 원래 끝(다음 날) 그대로, 시각만 고침
      await t.enterText(
        find.byKey(const ValueKey('log_edit_start_time')),
        '23:30',
      );
      await t.enterText(
        find.byKey(const ValueKey('log_edit_end_time')),
        '00:30',
      );
      await AppHarness.settle(t);
      await t.tap(find.text('저장'));
      await AppHarness.settle(t);
      final fixed = h.st.trackerLogs.firstWhere((l) => l.id == id);
      expect(fixed.endMs! - fixed.startMs, 60 * _min);
      expect(StudyDateUtils.formatHmFromEpochMs(fixed.startMs), '23:30');
      await h.dispose();
    });
  });

  group('주 시작 요일·나에게 맞추기', () {
    testWidgets('일요일 시작: 주 보기와 통계의 이번 주가 일요일부터', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      h.n.updateGeneralPlannerSettings(weekStartDay: 6);
      final today = h.st.todayIndex;
      final first = h.st.weekStartOf(today);
      expect(StudyDateUtils.weekdayOf(first), '일');
      expect(today - first, inInclusiveRange(0, 6));
      h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
      h.n.setCalendarViewMode(CalendarViewMode.week);
      await AppHarness.settle(t);
      final a = StudyDateUtils.dateFromDayIndex(first);
      expect(find.textContaining('${a.month}월 ${a.day}일 ~'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('나에게 맞추기에서 고른 값으로 설정을 열어도 멈추지 않음', (t) async {
      final h = await AppHarness.launch(t);
      appRouter.go(AppPage.onboarding.path);
      await AppHarness.settle(t);
      while (find.text('주 시작 요일').evaluate().isEmpty) {
        await t.tap(find.text('다음'));
        await AppHarness.settle(t);
      }
      await t.tap(find.text('월요일').last);
      await AppHarness.settle(t);
      await t.tap(find.text('일요일').last);
      await AppHarness.settle(t);
      // 하루 시작 시각 휠(issues_1208b AE): 시를 5로
      await t.tap(find.byKey(const ValueKey('onb_day_start_hour')));
      await AppHarness.settle(t);
      await t.enterText(find.byKey(AppWheelPicker.editKey), '5');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await AppHarness.settle(t);
      while (find.text('대시보드로').evaluate().isEmpty) {
        await t.tap(find.text('다음'));
        await AppHarness.settle(t);
      }
      await t.tap(find.text('대시보드로'));
      await AppHarness.settle(t);
      expect(h.st.weekStartDay, 6);
      expect(h.st.dayStartTime, '05:00');
      appRouter.go(AppPage.settings.path);
      await AppHarness.settle(t);
      expect(t.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('settings_week_start')),
          matching: find.text('일요일'),
        ),
        findsOneWidget,
      );
      await h.dispose();
    });
  });

  group('하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로', () {
    testWidgets('04:00일 때 02:30에 잰 기록은 어제, 00:00으로 바꾼 뒤에도 어제', (t) async {
      final h = await AppHarness.launch(t);
      expect(h.st.dayStartTime, '04:00');
      final today = h.st.todayIndex;
      final at0230 = StudyDateUtils.epochMsAt(today, 2 * 60 + 30);
      final back = at0230 - h.wallNow;
      h.setDeviceTimeBy(back);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(30 * _min);
      h.n.stopActiveTimer();
      h.n.finalizeStopResult(registerToPlanner: false);
      final log = h.st.trackerLogs.last;
      h.setDeviceTimeBy(-back);
      h.n.refreshClock();
      expect(h.st.dayOf(log.startMs), today - 1);
      final yesterday = totalMinutes(h.st, today - 1, today - 1);

      h.n.updateGeneralPlannerSettings(dayStartTime: '00:00');
      expect(h.st.dayOf(log.startMs), today - 1);
      expect(totalMinutes(h.st, today - 1, today - 1), yesterday);
      // 바꾼 뒤의 02:30은 새 값으로 그날
      final next0230 = StudyDateUtils.epochMsAt(today + 1, 2 * 60 + 30);
      expect(h.st.dayOf(next0230), today + 1);
      await h.dispose();
    });
  });

  group('여러 구간 세션', () {
    testWidgets('측정 중 계획을 옮기면 구간마다 그 계획의 제목', (t) async {
      final h = await AppHarness.launch(t);
      final bars = h.st.bars.where((b) => b.title.isNotEmpty).toList();
      final a = bars.first;
      final b = bars.firstWhere((x) => x.title != a.title);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.setTrackerTarget(TrackerTarget(nodeId: a.laneId, barId: a.id));
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(10 * _min);
      h.n.moveActiveTarget(TrackerTarget(nodeId: b.laneId, barId: b.id));
      h.jumpWallClock(5 * _min);
      h.n.stopActiveTimer();
      final sid = h.st.pendingStopResult!.sessionId;
      h.n.finalizeStopResult(registerToPlanner: false);
      final logs = h.st.trackerLogs.where((l) => l.sessionId == sid).toList()
        ..sort((x, y) => x.startMs.compareTo(y.startMs));
      expect([for (final l in logs) l.title], [a.title, b.title]);
      await h.dispose();
    });

    testWidgets('마지막 구간만 대상이 없어도 플래너에 등록할 수 있음(앞 구간만 등록)', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      final node = h.st.trackerTarget!.nodeId!;
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(10 * _min);
      h.n.moveActiveTarget(const TrackerTarget());
      h.jumpWallClock(5 * _min);
      h.n.stopActiveTimer();
      await AppHarness.settle(t);
      final btn = t.widget<FilledButton>(
        find.ancestor(
          of: find.text('플래너에 등록'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(btn.onPressed, isNotNull);
      final sid = h.st.pendingStopResult!.sessionId;
      btn.onPressed!();
      final logs = h.st.trackerLogs.where((l) => l.sessionId == sid).toList()
        ..sort((x, y) => x.startMs.compareTo(y.startMs));
      expect(
        [for (final l in logs) (l.nodeId, l.registered)],
        [(node, true), (null, false)],
      );
      await h.dispose();
    });
  });

  group('진행 중 시험의 템플릿이 없어져도', () {
    test('진행 중 시험은 시작할 때의 템플릿으로 감(목록에 없어도)', () {
      const tpl = ExamTemplate(
        id: 'x',
        name: '모의고사',
        kind: ExamKind.single,
        area: '',
        items: [ExamStepItem(subjectName: '국어', minutes: 80)],
      );
      final st = AppState.initial().copyWith(
        examTemplates: const [],
        activeExamRun: const ActiveExamRun(
          template: tpl,
          stepIndex: 0,
          stepStartMs: 0,
          overallStartMs: 0,
          outcomes: [],
        ),
      );
      expect(st.activeExamTemplate, same(tpl));
    });

    testWidgets('시험 전체 화면이 그려지고 끝까지 감', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.exam);
      h.n.startExam(h.st.examTemplates.first);
      h.n.setTimerFullscreen(true);
      await AppHarness.settle(t);
      expect(t.takeException(), isNull);
      h.n.setTimerFullscreen(false);
      await AppHarness.settle(t);
      h.n.stopEntireExam();
      h.n.finalizeStopResult(registerToPlanner: false);
      expect(h.st.startBlock, isNull);
      await h.dispose();
    });
  });

  group('∞ 보기 주 시작 요일', () {
    testWidgets('주 시작을 일요일로 하면 1행이 일요일부터, 머리 요일도 일부터', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      h.n.updateGeneralPlannerSettings(weekStartDay: 6);
      h.n.selectMainTab(.planner);
      h.n.setPlannerSubTab(.planner);
      h.n.setCalendarViewMode(.infinite);
      h.n.setInfiniteUnit(.week);
      // 기준점을 두 줄 내려 오늘 앞 줄(토요일)도 화면에 그려지게
      h.n.setInfiniteAnchorLine(2);
      await AppHarness.settle(t);
      if (!h.st.infiniteCalExpanded) {
        h.n.toggleInfiniteCalendarFold();
        await AppHarness.settle(t);
      }
      final today = h.st.todayIndex;
      final sun = h.st.weekStartOf(today);
      double yOf(int d) => t.getTopLeft(find.byKey(ValueKey('inf_day_$d'))).dy;
      expect(yOf(sun), yOf(today), reason: '일요일과 오늘이 같은 행');
      expect(yOf(sun + 6), yOf(today));
      expect(yOf(sun - 1), isNot(yOf(today)), reason: '토요일은 앞 행');
      final heads = [
        for (var k = 0; k < 7; k++)
          t
              .widget<Text>(
                find.descendant(
                  of: find.byKey(ValueKey('inf_wd_$k')),
                  matching: find.byType(Text),
                ),
              )
              .data,
      ];
      expect(heads, ['일', '월', '화', '수', '목', '금', '토']);
      await h.dispose();
    });
  });
}
