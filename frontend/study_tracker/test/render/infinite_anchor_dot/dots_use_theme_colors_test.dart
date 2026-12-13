// 기능: 측정 중 점·∞ 노란 점 색: 테마 색
// 근거: 근거 못 찾음
// 옮기기 전: test/av_fixes_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이·
// 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸
// 포커스 유지.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/ui/pages/dashboard/today_study_levels.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('${theme.name}: 측정 중 점과 노란 점이 테마 색을 쓴다', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.light]),
          darkTheme: ThemeData(extensions: const [AppColors.dark]),
          themeMode: theme,
          home: const Scaffold(body: Center(child: MeasuringDot())),
        ),
      );
      final ctx = t.element(find.byType(MeasuringDot));
      final box = t.widget<Container>(
        find.descendant(
          of: find.byType(MeasuringDot),
          matching: find.byType(Container),
        ),
      );
      expect((box.decoration! as BoxDecoration).color, ctx.colors.measuring);
      expect(
        ctx.colors.measuring,
        theme == ThemeMode.dark
            ? AppColors.dark.measuring
            : AppColors.light.measuring,
      );
    });
  }

  testWidgets('∞ 보기 노란 점은 AppColors.anchorDot', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.infinite);
    await AppHarness.settle(t);
    final dot = find.byKey(const ValueKey('inf_anchor_dot'));
    expect(dot, findsOneWidget);
    final colors = find
        .descendant(of: dot, matching: find.byType(Container))
        .evaluate()
        .map((e) => (e.widget as Container).decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color);
    expect(colors, contains(AppColors.light.anchorDot));
    await h.dispose();
  });
}
