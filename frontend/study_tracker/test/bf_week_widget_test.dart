// issues_1208b BF: 대시보드 일주일 기록 — 고른 날은 회색 사각형 대신 기준선의 그 날 폭만
// 프라임 색, '누르면 분석으로' 삭제. 분석 '날짜별 시간'도 같은 모양(2026-12-10).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/ui/widget/chart/grouped_bar_chart.dart';

import 'helpers/app_harness.dart';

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
  for (final w in const [320.0, 600.0, 840.0, 1280.0]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('폭 $w 배율 $scale: 대시보드 일주일 기록은 기준선 표시, 아래 안내 글자 없음', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await AppHarness.launch(t, size: Size(w, 900));
        h.n.setDashboardWidgets(const ['week']);
        h.n.selectMainTab(.dash);
        await AppHarness.settle(t);
        final card = find.byKey(const ValueKey('dash_card_week'));
        expect(card, findsOneWidget);
        expect(_selLineIn(t, card), t.element(card).colors.pri);
        expect(find.text('누르면 분석으로'), findsNothing);
        expect(find.byKey(const ValueKey('dash_week_bottom')), findsNothing);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }

  testWidgets('분석 날짜별 시간도 대시보드와 같은 기준선 표시', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(MainNavTab.analysis);
    await AppHarness.settle(t);
    final page = find.byType(Scaffold).first;
    expect(_selLineIn(t, page), t.element(page).colors.pri);
    await h.dispose();
  });
}
