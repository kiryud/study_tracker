// 기능: 로그인 유지: 다시 켜도 그 계정과 데이터
// 근거: 근거 못 찾음
// 옮기기 전: test/audit_stage2_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 2단계: 로그인·저장소 P0 재현 테스트
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('#6 다시 켜도 로그인이 유지됨', () {
    testWidgets('로그인하고 고친 뒤 앱을 다시 켜면 그 계정과 그 데이터', (t) async {
      var h = await AppHarness.launch(t);
      await t.runAsync(() => h.n.login(id: 'kim', password: 'pw'));
      final uuid = h.st.user.uuid;
      h.n.updateMotivationBand(quote: '계정 문구');
      await AppHarness.settle(t);

      h = await h.relaunch();
      expect(h.st.user.isGuest, isFalse);
      expect(h.st.user.uuid, uuid);
      expect(h.st.motivationQuote, '계정 문구');

      // 로그아웃하고 다시 켜면 게스트
      await t.runAsync(() => h.n.logout());
      h = await h.relaunch();
      expect(h.st.user.isGuest, isTrue);
      expect(h.st.motivationQuote, isNot('계정 문구'));
      await h.dispose();
    });
  });
}
