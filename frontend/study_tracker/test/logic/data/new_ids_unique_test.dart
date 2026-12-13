import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('새 id', () {
    testWidgets('연달아 만든 계획·기록·루틴·투두의 id가 겹치지 않음', (t) async {
      final h = await AppHarness.launch(t);
      final lane = h.st.lanes.first.id;
      final today = h.st.todayIndex;
      for (var k = 0; k < 3; k++) {
        h.n.addPlanFromInput(
          laneId: lane,
          kind: '해야 하는 것',
          title: '계획 $k',
          startDay: today,
          endDay: today,
        );
        h.n.addPlannerRecordFromInput(day: today, laneId: lane, title: '기록 $k');
        h.n.addRoutineEntry(title: '루틴 $k', weekdays: RoutineEntry.everyDay);
        h.n.addTodoEntry('투두 $k');
      }
      Set<String> ids(Iterable<String> xs) => xs.toSet();
      expect(ids(h.st.bars.map((b) => b.id)).length, h.st.bars.length);
      expect(
        ids(h.st.plannerRecords.map((b) => b.id)).length,
        h.st.plannerRecords.length,
      );
      expect(ids(h.st.routines.map((b) => b.id)).length, h.st.routines.length);
      expect(ids(h.st.todos.map((b) => b.id)).length, h.st.todos.length);
      await h.dispose();
    });
  });
}
