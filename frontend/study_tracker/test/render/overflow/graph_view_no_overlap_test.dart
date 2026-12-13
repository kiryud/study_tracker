// 기능: 분석 그래프 뷰: 배치
// 근거: 근거 못 찾음
// 옮기기 전: test/stage_d_charts_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _sizes = [
  Size(360, 780),
  Size(700, 1000),
  Size(1280, 800),
  Size(844, 390),
];

void main() {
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
  });
}
