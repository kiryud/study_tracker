import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('새 계획의 분량은 사용자가 넣은 값(없으면 0, 지어내지 않음)', (t) async {
    final h = await AppHarness.launch(t);
    final lane = h.st.lanes.first.id;
    final today = h.st.todayIndex;
    h.n.addPlanFromInput(
      laneId: lane,
      kind: '해야 하는 것',
      title: '분량 없음',
      startDay: today,
      endDay: today,
    );
    final none = h.st.bars.firstWhere((b) => b.title == '분량 없음');
    expect((none.total, none.unit), (0, ''));
    h.n.addPlanFromInput(
      laneId: lane,
      kind: '해야 하는 것',
      title: '분량 있음',
      startDay: today,
      endDay: today,
      total: 6,
      unit: '단원',
    );
    final some = h.st.bars.firstWhere((b) => b.title == '분량 있음');
    expect((some.total, some.unit), (6, '단원'));
    await h.dispose();
  });
}
