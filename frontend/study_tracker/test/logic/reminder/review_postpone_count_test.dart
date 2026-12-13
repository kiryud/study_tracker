import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('복습 미루기', () {
    testWidgets('어제 놓친 복습을 미루면 미룸은 한 번만 늘어남', (t) async {
      final h = await AppHarness.launch(t);
      final v = h.st.reviews.firstWhere(
        (r) => r.status == .inProgress && r.dueDay != null,
      );
      final before = v.postponements;
      // 기한 다음 날로
      h.jumpWallClock((v.dueDay! + 1 - h.st.todayIndex) * 24 * 3600 * 1000);
      await h.advance(1000);
      expect(
        h.st.reviews
            .firstWhere((r) => r.id == v.id)
            .isMissedAt(h.st.todayIndex),
        isTrue,
      );
      h.n.postponeReview(v.id);
      final after = h.st.reviews.firstWhere((r) => r.id == v.id);
      expect(after.postponements, before + 1);
      expect(after.effectivePostponementsAt(h.st.todayIndex), before + 1);
      await h.dispose();
    });
  });
}
