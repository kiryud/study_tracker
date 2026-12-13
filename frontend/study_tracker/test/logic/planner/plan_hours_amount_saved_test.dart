// 기능: 시간식 계획: 시간 양 저장
// 근거: 근거 못 찾음
// 옮기기 전: test/plan_lane_tree_test.dart
//
// 옮기기 전 머리말:
// 계획 입력의 '영역·노드' 칸 옆 고르기 트리: 그 자리에서 노드를 만들고 고른다
// (뼈대 설계 '대상 고르기'의 +).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

void main() {
  hoursMain();
}

// 시간식 계획: '시간 양'에 적은 값이 계획 분량으로 저장된다
void hoursMain() {
  testWidgets('시간식 계획의 시간 양이 저장된다', (t) async {
    final h = await AppHarness.launch(t);
    h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
    await AppHarness.settle(t);
    final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id));
    h.n.requestPlanner(PlanInputRequest(lane.id));
    await AppHarness.settle(t);
    await t.tap(find.text('시간식'));
    await AppHarness.settle(t);
    await t.enterText(find.byKey(const ValueKey('plan_hours')), '2');
    final before = h.st.bars.length;
    await t.tap(find.text('저장'));
    await AppHarness.settle(t);
    expect(h.st.bars.length, before + 1);
    final b = h.st.bars.last;
    expect((b.kind, b.total, b.unit), ('시간식', 2, '시간'));
    await h.dispose();
  });
}
