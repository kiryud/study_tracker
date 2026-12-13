// 기능: 구조 편집: 영역(루트) 표시와 순서
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:390, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:128, spec/decisions.md:136
// 옮기기 전: test/audit_stage3_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 3단계: 구조 편집·영역 우선순위 재현 테스트
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../helpers/app_harness.dart';

Future<void> _openStructure(AppHarness h) async {
  h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
  await AppHarness.settle(h.t);
  await h.t.tap(find.text('구조 편집').first);
  await AppHarness.settle(h.t);
}

Finder _areaRow(TreeNode root) => find.byKey(ValueKey('timer_row_${root.id}'));

void main() {
  group('#9 구조 편집은 트리 루트를 그린다', () {
    testWidgets('예시 데이터에 새 영역을 더하면 구조 편집에 나옴', (t) async {
      final h = await AppHarness.launch(t);
      final area = h.n.addNode(name: '새 영역');
      h.n.addNode(parentId: area, name: '첫 대상');
      final root = h.st.tree.rootNamed('새 영역')!;
      await _openStructure(h);
      await t.scrollUntilVisible(
        _areaRow(root),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(_areaRow(root), findsOneWidget);
      // 모든 루트가 나옴
      for (final r in h.st.tree.roots) {
        expect(
          h.st.areaRootsAt(h.st.todayIndex).map((x) => x.id),
          contains(r.id),
        );
      }
      await h.dispose();
    });

    testWidgets('데이터 초기화 뒤 영역을 만들면 구조 편집에 나옴', (t) async {
      final h = await AppHarness.launch(t);
      await t.runAsync(() => h.n.resetAppData());
      final area = h.n.addNode(name: '운동');
      h.n.addNode(parentId: area, name: '달리기');
      final root = h.st.tree.rootNamed('운동')!;
      await _openStructure(h);
      expect(_areaRow(root), findsOneWidget);
      await h.dispose();
    });

    testWidgets('드래그로 순서를 바꾸면 규칙에 루트 id로 남음', (t) async {
      final h = await AppHarness.launch(t);
      final before = [for (final r in h.st.areaRootsAt(h.st.todayIndex)) r.id];
      h.n.reorderAreaPriorityInCurrentPeriod(0, 2);
      final after = [for (final r in h.st.areaRootsAt(h.st.todayIndex)) r.id];
      expect(after, [before[1], before[0], ...before.skip(2)]);
      final rule = h.st.priorityAtDay(h.st.todayIndex)!;
      expect(rule.areaOrder.every(h.st.tree.contains), isTrue);
      await h.dispose();
    });
  });
}
