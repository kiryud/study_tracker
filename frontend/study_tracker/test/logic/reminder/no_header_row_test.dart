// 기능: 리마인더: 본문 위 날짜·설정 줄 없음
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_header_v_test.dart
//
// 옮기기 전 머리말:
// issues_1208 V: 리마인더 본문 위 [날짜 | 톱니] 줄 삭제(모든 하위 화면)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

  testWidgets('리마인더 모든 하위 화면에 날짜·설정 버튼 없음', (t) async {
    final h = await AppHarness.launch(t);
    h.n.selectMainTab(.reminder);
    await AppHarness.settle(t);
    for (final b in ReminderBranch.values) {
      h.n.setReminderBranch(b);
      await AppHarness.settle(t);
      expect(find.byTooltip('리마인더 설정'), findsNothing, reason: '$b');
      expect(
        find.text(StudyDateUtils.formatMonthDayWeek(h.st.todayIndex)),
        findsNothing,
        reason: '$b',
      );
    }
    await h.dispose();
  });
}
