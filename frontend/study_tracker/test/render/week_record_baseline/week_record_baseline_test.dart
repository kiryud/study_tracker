// 기능: 일주일 기록: 고른 날은 기준선에 표시
// 근거: spec/decisions.md:79
// 옮기기 전: test/bf_week_widget_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BF: 대시보드 일주일 기록 — 고른 날은 회색 사각형 대신 기준선의 그 날 폭만
// 프라임 색, '누르면 분석으로' 삭제. 분석 '날짜별 시간'도 같은 모양(2026-12-10).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/ui/widget/chart/grouped_bar_chart.dart';

import '../../helpers/app_harness.dart';

/// [scope] 안 그래프 페인터의 고른 날 기준선 색. 옅은 바탕(selTint)은 없다.
Color _selLineIn(WidgetTester t, Finder scope) {
  final paint = t
      .widgetList<CustomPaint>(
        find.descendant(
          of: find.descendant(
            of: scope,
            matching: find.byType(GroupedBarChart),
          ),
          matching: find.byType(CustomPaint),
        ),
      )
      .firstWhere((w) => '${w.painter.runtimeType}' == '_GroupedBarPainter');
  final painter = paint.painter! as dynamic;
  expect(() => painter.selTint, throwsNoSuchMethodError);
  return painter.selLine as Color;
}

void main() {
  testWidgets('분석 날짜별 시간도 대시보드와 같은 기준선 표시', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(MainNavTab.analysis);
    await AppHarness.settle(t);
    final page = find.byType(Scaffold).first;
    expect(_selLineIn(t, page), t.element(page).colors.pri);
    await h.dispose();
  });
}
