// 기능: 시험: 과목마다 실제 시작 시각으로 기록
// 근거: 근거 못 찾음
// 옮기기 전: test/audit_stage1_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 1단계: 시간·측정 기록 P0 재현 테스트
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import '../../helpers/app_harness.dart';

void main() {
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
}
