// 기능: 주 시작 요일 설정
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:684
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import '../../helpers/app_harness.dart';

void main() {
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
}
