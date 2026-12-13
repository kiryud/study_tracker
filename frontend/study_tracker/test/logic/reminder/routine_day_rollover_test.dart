import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/inbox.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('루틴 날짜 넘김', () {
    testWidgets('오늘 했음 표시는 다음 날 풀리고 알림함에 다시 뜸', (t) async {
      final h = await AppHarness.launch(t);
      h.n.updateGeneralPlannerSettings(pushRoutine: true);
      final r = h.st.inboxRoutines.firstWhere((r) => !r.hasQty);
      h.n.toggleRoutine(r.id, true);
      expect(h.st.inboxRoutines.any((x) => x.id == r.id), isFalse);
      h.jumpWallClock(24 * 3600 * 1000);
      await h.advance(1000);
      expect(
        h.st.inboxRoutines.any((x) => x.id == r.id),
        isTrue,
        reason: '어제 한 루틴이 오늘도 했음으로 남음',
      );
      await h.dispose();
    });
  });
}
