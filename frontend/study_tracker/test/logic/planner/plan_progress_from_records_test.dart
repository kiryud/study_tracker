import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/plan_progress.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('계획 진행 계산', () {
    testWidgets('계획에 이은 한 일 기록의 양(숫자, 없으면 1)이 진행에 더해짐', (t) async {
      final h = await AppHarness.launch(t);
      final bar = h.st.bars.firstWhere((b) => b.todoId == null && b.total > 0);
      final before = h.st.doneOf(bar);
      h.n.addPlannerRecordFromInput(
        day: h.st.todayIndex,
        laneId: bar.laneId,
        barId: bar.id,
        title: '',
        amountText: '3${bar.unit}',
      );
      expect(h.st.doneOf(bar), before + 3);
      h.n.addPlannerRecordFromInput(
        day: h.st.todayIndex,
        laneId: bar.laneId,
        barId: bar.id,
        title: '',
      );
      expect(h.st.doneOf(bar), before + 4, reason: '양이 없으면 1');
      expect(
        h.st.bars.firstWhere((b) => b.id == bar.id).done,
        bar.done,
        reason: '직접 넣은 양은 그대로(계산 값은 저장 안 함)',
      );
      await h.dispose();
    });
  });
}
