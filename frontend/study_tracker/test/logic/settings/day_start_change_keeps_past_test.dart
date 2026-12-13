// 기능: 하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:681
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_stats.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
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
}
