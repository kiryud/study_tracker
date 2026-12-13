// 기능: 캘린더 계획/기록 칸: 켜진 칸 표시
// 근거: spec/decisions.md:40
// 옮기기 전: test/av_fixes_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이·
// 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸
// 포커스 유지.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

  testWidgets('캘린더 계획/기록 칸: 켜진 칸은 프라임 바탕 + 흰 글자, 굵기 차이 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(CalendarViewMode.month);
    await AppHarness.settle(t);
    final c = AppColors.light;
    for (final key in ['cal_show_plans', 'cal_show_records']) {
      final f = find.byKey(ValueKey(key));
      expect(f, findsOneWidget);
      final box = t.widget<Container>(
        find.descendant(of: f, matching: find.byType(Container)).first,
      );
      final text = t.widget<Text>(
        find.descendant(of: f, matching: find.byType(Text)),
      );
      final on = box.color == c.pri;
      expect(text.style!.fontWeight, isNull, reason: '$key 굵기 없음');
      expect(text.style!.color, on ? c.onPri : c.mute);
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
