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

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('J-2 리마인더 화면에는 오늘 남은 것이 없다', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(MainNavTab.reminder);
    await AppHarness.settle(t);
    expect(find.textContaining('오늘 남은 것'), findsNothing);
    await h.dispose();
  });
}
