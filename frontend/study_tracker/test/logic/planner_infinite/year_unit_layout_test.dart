import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;

Future<AppHarness> _openInfinite(
  WidgetTester t, {
  Size size = const Size(1280, 900),
  PlannerUnit unit = .week,
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('연 단위: 왼쪽 연도 줄과 본문 오늘 선이 같은 줄에 있다', (t) async {
    final h = await _openInfinite(t, unit: .year);
    final year = StudyDateUtils.dateFromDayIndex(h.st.todayIndex).year;
    final rowMid = t.getCenter(find.text('$year')).dy;
    // 오늘 가로선의 '오늘' 꼬리표(선 위 9px)가 연도 줄 안에 있어야 한다
    final todayTags = find
        .text('오늘')
        .evaluate()
        .map((e) => t.getRect(find.byWidget(e.widget).first));
    expect(
      todayTags.any((r) => (r.center.dy - rowMid).abs() < _cell),
      isTrue,
      reason: '연도 줄 $rowMid · 오늘 표시 ${todayTags.map((r) => r.center.dy)}',
    );
    await h.dispose();
  });
}
