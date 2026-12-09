// spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/ui/widget/chart/grouped_bar_chart.dart';
import 'package:study_tracker/ui/widget/chart/study_time_chart.dart';

import 'helpers/app_harness.dart';

const _sizes = [
  Size(360, 780),
  Size(700, 1000),
  Size(1280, 800),
  Size(844, 390),
];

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

  group('D-2 그래프 뷰', () {
    for (final size in _sizes) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()}: 점·이름이 서로 겹치지 않고 진도 막대가 없다',
        (t) async {
          final h = await AppHarness.launch(t, size: size);
          h.n.selectMainTab(.analysis);
          h.n.setAnalysisSubTab(AnalysisSubTab.graph);
          await AppHarness.settle(t);
          expect(t.takeException(), isNull);
          final dots = find.byWidgetPredicate((w) {
            final k = w.key;
            return k is ValueKey<String> && k.value.startsWith('graph_node_');
          }, skipOffstage: false);
          expect(dots, findsWidgets);
          final boxes = <String, Rect>{};
          for (final e in dots.evaluate()) {
            final key = e.widget.key! as ValueKey<String>;
            final dot = find.byKey(key, skipOffstage: false);
            final col = find
                .ancestor(of: dot, matching: find.byType(Column))
                .first;
            final label = find.descendant(
              of: col,
              matching: find.byType(Text),
              skipOffstage: false,
            );
            boxes[key.value] = t.getRect(dot).expandToInclude(t.getRect(label));
          }
          final ids = boxes.keys.toList();
          for (var i = 0; i < ids.length; i++) {
            for (var j = i + 1; j < ids.length; j++) {
              final o = boxes[ids[i]]!.intersect(boxes[ids[j]]!);
              expect(
                o.width > 0.5 && o.height > 0.5,
                isFalse,
                reason: '${ids[i]} · ${ids[j]} 겹침',
              );
            }
          }
          expect(find.byType(LinearProgressIndicator), findsNothing);
          await h.dispose();
        },
      );
    }

    // 2026-12-09 사용자 화면: 큰 화면에서 그래프가 위쪽 500 높이·폭 720에만 몰림
    for (final size in const [Size(834, 1194), Size(1280, 900)]) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()}: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다',
        (t) async {
          final h = await AppHarness.launch(t, size: size);
          h.n.selectMainTab(.analysis);
          h.n.setAnalysisSubTab(AnalysisSubTab.graph);
          await AppHarness.settle(t);
          final view = t.getRect(
            find.byKey(const ValueKey('graph_canvas_scroll')),
          );
          final canvas = t.getRect(find.byKey(const ValueKey('graph_canvas')));
          // 캔버스 = 칩 아래 남은 영역 전체(화면 아래 끝까지)
          expect(view.bottom, closeTo(size.height, 0.5));
          expect(canvas.width, closeTo(view.width, 0.5));
          expect(canvas.height, greaterThanOrEqualTo(view.height - 0.5));
          Rect? span;
          for (final e in find.byWidgetPredicate((w) {
            final k = w.key;
            return k is ValueKey<String> && k.value.startsWith('graph_node_');
          }).evaluate()) {
            final r = t.getRect(find.byWidget(e.widget));
            span = span?.expandToInclude(r) ?? r;
          }
          expect(span!.width, greaterThan(canvas.width * 0.6));
          expect(span.height, greaterThan(canvas.height * 0.6));
          // 노드를 골라 아래 창이 떠도 배치는 그대로(캔버스 크기 유지)
          final lane = h.st.lanes.firstWhere((l) => !l.isHidden);
          final dot = find.byKey(ValueKey('graph_node_${lane.id}'));
          final before = t.getSize(find.byKey(const ValueKey('graph_canvas')));
          await t.tap(dot);
          await AppHarness.settle(t);
          expect(find.text('플래너로 가기'), findsOneWidget);
          expect(t.getSize(find.byKey(const ValueKey('graph_canvas'))), before);
          expect(t.takeException(), isNull);
          await h.dispose();
        },
      );
    }
  });
}
