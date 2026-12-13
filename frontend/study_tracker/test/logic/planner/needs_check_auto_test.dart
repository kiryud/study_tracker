import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('확인 필요 자동 생성', () {
    testWidgets('기한이 지났는데 기록이 없는 계획은 확인 필요가 되고, 기록이 있으면 안 됨', (t) async {
      final h = await AppHarness.launch(t);
      final today = h.st.todayIndex;
      final lane = h.st.lanes.first;
      h.n.addPlanFromInput(
        laneId: lane.id,
        title: '기록 없는 계획',
        kind: '해야 하는 것',
        startDay: today,
        endDay: today,
      );
      h.n.addPlanFromInput(
        laneId: lane.id,
        title: '기록 있는 계획',
        kind: '해야 하는 것',
        startDay: today,
        endDay: today,
      );
      final empty = h.st.bars.firstWhere((b) => b.title == '기록 없는 계획');
      final done = h.st.bars.firstWhere((b) => b.title == '기록 있는 계획');
      h.n.addPlannerRecordFromInput(
        day: today,
        laneId: lane.id,
        barId: done.id,
        title: '',
      );
      expect(h.st.checks.where((c) => c.planId == empty.id), isEmpty);

      h.jumpWallClock(24 * 3600 * 1000);
      await h.advance(1000);
      final made = h.st.checks.where((c) => c.planId == empty.id).toList();
      expect(made.length, 1);
      expect(
        (made.single.day, made.single.status),
        (today, PlanCheckStatus.pending),
      );
      expect(h.st.checks.where((c) => c.planId == done.id), isEmpty);

      // 처리한 뒤에도 다시 만들지 않음
      h.n.markCheckDone(made.single.id);
      h.jumpWallClock(24 * 3600 * 1000);
      await h.advance(1000);
      expect(h.st.checks.where((c) => c.planId == empty.id).length, 1);
      await h.dispose();
    });
  });
}
