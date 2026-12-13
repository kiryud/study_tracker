// 기능: ∞ 보기: 주 시작 요일
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:684
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import '../../helpers/app_harness.dart';

void main() {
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
