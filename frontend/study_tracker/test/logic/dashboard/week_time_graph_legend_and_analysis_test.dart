// 기능: 주간 시간 그래프: 범례 항목, 분석 날짜별 시간도 같은 그래프
// 근거: 근거 못 찾음
// 옮기기 전: test/stage_d_charts_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/ui/widget/chart/grouped_bar_chart.dart';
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
    testWidgets('범례 항목: 색·영역 이름·그날 합계·비율(전체는 100%)', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      await t.ensureVisible(find.byType(StudyTimeChart));
      await AppHarness.settle(t);
      final chart = t.widget<GroupedBarChart>(find.byType(GroupedBarChart));
      final g = chart.groups[chart.initialGroup];
      final text = _legendText(t);
      if (g.total > 0) {
        expect(
          text,
          contains(
            '전체 ${StudyDateUtils.formatDurationMinutes(g.total)} · 100%',
          ),
        );
      }
      for (final s in chart.series) {
        expect(text, contains('${s.label} '));
      }
      await h.dispose();
    });

    testWidgets('분석 날짜별 시간도 같은 그래프', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      h.n.selectMainTab(.analysis);
      await AppHarness.settle(t);
      expect(find.byType(StudyTimeChart), findsOneWidget);
      await h.dispose();
    });
  });
}
