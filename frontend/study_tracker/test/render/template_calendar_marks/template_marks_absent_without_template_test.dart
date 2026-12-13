// 기능: 기간 템플릿의 캘린더 표시
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:526, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:527, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:528, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:529, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:530
// 옮기기 전: test/period_template_calendar_test.dart
//
// 옮기기 전 머리말:
// 뼈대 설계 '기간 템플릿 관리와 캘린더 표시': 연은 달 이름 아래 이름표, 월은 날짜
// 칸 위쪽 띠(시작 칸과 주의 첫 칸에만 이름), ∞는 특이사항 열 안 세로 선, 주·일은
// "수업 · 2학기"처럼 이름이 붙은 블록.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('템플릿이 없으면 띠·이름표·선이 없다', (t) async {
    final h = await AppHarness.launch(
      t,
      size: const Size(390, 844),
      overrides: [
        ...AppHarness.offlineServer,
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
      ],
    );
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.month);
    await AppHarness.settle(t);
    expect(
      find.byWidgetPredicate((w) => '${w.key}'.contains('month_tpl_')),
      findsNothing,
    );
    h.n.setCalendarViewMode(.year);
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('year_tpl_1')), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
