// 기능: 주간 시간 그래프(대시보드·분석 공용)
// 근거: 근거 못 찾음
// 옮기기 전: test/stage_d_charts_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/ui/widget/chart/study_time_chart.dart';

import '../../helpers/app_harness.dart';

String _legendText(WidgetTester t) => find
    .descendant(
      of: find.byKey(const ValueKey('bar_legend')),
      matching: find.byType(Text),
    )
    .evaluate()
    .map((e) => (e.widget as Text).data)
    .join(' | ');

void main() {
  group('D-1 주간 시간 그래프', () {
    testWidgets('대시보드 일주일 기록: 공용 그래프, 범례 기본은 오늘, 요일을 누르면 그날', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      final chart = find.byType(StudyTimeChart);
      await t.ensureVisible(chart);
      await AppHarness.settle(t);
      expect(chart, findsOneWidget);
      final today = h.st.todayIndex;
      expect(
        _legendText(t),
        startsWith(StudyDateUtils.formatMonthDayWeek(today)),
      );
      expect(_legendText(t), contains('전체 '));
      // 첫 요일(주 시작) 묶음을 누르면 범례가 그날로
      final first = h.st.weekStartOf(today);
      final area = find.byKey(const ValueKey('bar_chart_area'));
      final r = t.getRect(area);
      await t.tapAt(Offset(r.left + r.width / 14, r.center.dy));
      await AppHarness.settle(t);
      expect(
        _legendText(t),
        startsWith(StudyDateUtils.formatMonthDayWeek(first)),
      );
      await h.dispose();
    });
  });
}
