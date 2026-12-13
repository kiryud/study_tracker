// 기능: 자정을 넘긴 기록: 일 보기와 기록 고치기
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:681, CLAUDE.md:64, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:683
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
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
}
