// 기능: 그래프 뷰: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다
// 근거: 근거 못 찾음
// 옮기기 전: test/stage_d_charts_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('D-2 그래프 뷰', () {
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
