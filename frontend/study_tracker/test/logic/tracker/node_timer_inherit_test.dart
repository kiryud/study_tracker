// 기능: 포모도로 시간: 중간 노드 값을 아래 대상이 물려받음
// 근거: 근거 못 찾음
// 옮기기 전: test/audit_stage5_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 5단계: 데이터 정합성 재현 테스트
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('중간 노드 포모도로 시간', () {
    testWidgets('구조 편집에 중간 노드 줄이 있고, 정한 값을 그 아래 대상이 물려받음', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      final leaf = h.st.lanes.first.id;
      final mid = h.st.tree.nodeOf(leaf)!.parentId!;
      expect(h.st.tree.nodeOf(mid)!.isRoot, isFalse, reason: '중간 노드');

      h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
      await AppHarness.settle(t);
      await t.tap(find.text('구조 편집').first);
      await AppHarness.settle(t);
      // 트리는 영역만 펼쳐 열린다: 중간 노드까지 경로를 펼친다
      for (final a in h.st.tree.ancestors(mid).skip(1)) {
        if (a.id == mid) break;
        await t.tap(
          find.descendant(
            of: find.byKey(ValueKey('timer_row_${a.id}')),
            matching: find.byIcon(LucideIcons.chevronRight),
          ),
        );
        await AppHarness.settle(t);
      }
      expect(find.byKey(ValueKey('timer_row_$mid')), findsOneWidget);

      h.n.setNodeTimer(nodeId: mid, focusMin: 45, breakMin: 9);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.pomo);
      h.n.setTrackerTarget(TrackerTarget(nodeId: leaf));
      h.n.startOrTogglePauseTimer();
      expect((h.st.activeRun!.focusMin, h.st.activeRun!.breakMin), (45, 9));
      h.n.discardActiveTimer();

      h.n.resetNodeTimer(mid);
      expect(h.st.tree.nodeOf(mid)!.timer, isNull);
      await h.dispose();
    });
  });
}
