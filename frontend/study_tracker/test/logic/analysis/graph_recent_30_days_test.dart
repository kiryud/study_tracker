import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_stats.dart';

import '../../helpers/app_harness.dart';

void main() {
  group("그래프 '최근 30일 활동'(결정 9: 30일 공부 시간으로 색 진하기)", () {
    testWidgets('노드 시간은 아래 노드 기록까지 더하고, 30일 밖은 뺌', (t) async {
      final h = await AppHarness.launch(t);
      final st = h.st;
      final from = st.todayIndex - 29;
      final by = minutesRolledUp(st, from, st.todayIndex);
      for (final l in st.lanes) {
        var want = 0.0;
        for (final e in studyEntries(st, from, st.todayIndex)) {
          if (e.minutes == null || e.nodeId == null) continue;
          if (st.tree.ancestors(e.nodeId).any((n) => n.id == l.id) ||
              e.nodeId == l.id) {
            want += e.minutes!;
          }
        }
        expect(by[l.id] ?? 0, want, reason: l.path);
      }
      expect(by.values.any((v) => v > 0), isTrue, reason: '예시 데이터에 30일 기록이 있음');
      await h.dispose();
    });

    testWidgets('칩을 고르면 가장 많이 한 노드가 가장 진하고, 상세에 30일 시간', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      h.n.selectMainTab(.analysis);
      h.n.setAnalysisSubTab(.graph);
      await AppHarness.settle(t);
      await t.tap(find.text('최근 30일 활동'));
      await AppHarness.settle(t);
      final st = h.st;
      final by = minutesRolledUp(st, st.todayIndex - 29, st.todayIndex);
      final lanes = st.lanes.where((l) => !l.isHidden).toList()
        ..sort((a, b) => (by[b.id] ?? 0).compareTo(by[a.id] ?? 0));
      final top = lanes.first;
      double alphaOf(String id) {
        final box = t.widget<Container>(find.byKey(ValueKey('graph_node_$id')));
        return (box.decoration! as BoxDecoration).color!.a;
      }

      expect(alphaOf(top.id), closeTo(0.7, 0.01));
      final idle = lanes.where((l) => (by[l.id] ?? 0) == 0);
      for (final l in idle) {
        expect(alphaOf(l.id), closeTo(0.2, 0.01), reason: l.path);
      }
      await t.tap(find.byKey(ValueKey('graph_node_${top.id}')));
      await AppHarness.settle(t);
      expect(
        find.textContaining(
          '최근 30일: ${StudyDateUtils.formatDurationMinutes(by[top.id]!)}',
        ),
        findsOneWidget,
      );
      await h.dispose();
    });
  });
}
