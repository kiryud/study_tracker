// 기능: 리마인더 미니 탭: 점 없음
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_stage_e_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 E: 리마인더 위 미니 탭의 "오늘 할 일 있음" 점 삭제
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import '../../helpers/app_harness.dart';

void main() {
  // 360: 아이콘만, 1280: 아이콘 옆 이름
  for (final size in const [Size(360, 780), Size(1280, 800)]) {
    testWidgets('${size.width.toInt()}: 미니 탭 칸에 점이 없다', (t) async {
      final h = await AppHarness.launch(t, size: size);
      h.n.selectMainTab(.reminder);
      await AppHarness.settle(t);
      final cells = find.byType(NavTabCell);
      expect(cells, findsWidgets);
      final dots = find.descendant(
        of: cells,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(dots, findsNothing);
      await h.dispose();
    });
  }
}
