// 기능: '오늘 남은 것'은 대시보드 리마인더 카드에
// 근거: 근거 못 찾음
// 옮기기 전: test/cleanup_j_test.dart
//
// 옮기기 전 머리말:
// issues_1208 J-1·J-2: 목표 그래프 아래 안내 문장 없음·2층 경로 표시,
// '오늘 남은 것'은 리마인더가 아니라 대시보드 리마인더 카드에.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/reminder_today.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('J-2 대시보드 리마인더 카드: 오늘 남은 것 = 루틴·복습·투두 남은 수', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(MainNavTab.dash);
    await AppHarness.settle(t);
    final f = find.byKey(const ValueKey('dash_reminder_left'));
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final left = h.st.reminderLeftToday;
    expect(
      t.widget<Text>(f).data,
      left > 0 ? '오늘 남은 것 $left' : '오늘 할 것을 다 했어요',
    );
    await h.dispose();
  });
}
