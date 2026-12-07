// 감사(spec/audit_gemini_1207.md) 2단계: 로그인·저장소 P0 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/remote/service/auth_api_service.dart';

import 'helpers/app_harness.dart';

void main() {
  group('#7 로그인·로그아웃이 다른 프로필 DB를 덮어쓰지 않음', () {
    testWidgets('게스트 → 로그인 → 고침 → 로그아웃 → 다시 로그인', (t) async {
      var h = await AppHarness.launch(t);
      final guestQuote = h.st.motivationQuote;
      final guestLogs = h.st.trackerLogs.length;
      expect(guestLogs, greaterThan(0), reason: '예시 데이터가 있는 상태');

      // 처음 로그인: 계정 DB가 비어 있어 게스트 데이터를 옮김
      await t.runAsync(() => h.n.login(id: 'kim', password: 'pw'));
      final uuid = h.st.user.uuid;
      expect(h.st.user.isGuest, isFalse);
      expect(h.st.trackerLogs.length, guestLogs);

      // 계정에서 고침
      h.n.updateMotivationBand(quote: '계정에서 쓴 문구');
      await AppHarness.settle(t);

      // 로그아웃: 게스트 DB는 로그인 전 그대로(계정 데이터가 들어가지 않음)
      await t.runAsync(() => h.n.logout());
      expect(h.st.user.isGuest, isTrue);
      expect(h.st.motivationQuote, guestQuote);

      // 게스트에서 고친 뒤 다시 로그인: 계정 DB가 게스트 상태로 덮이지 않음
      h.n.updateMotivationBand(quote: '게스트에서 쓴 문구');
      await AppHarness.settle(t);
      await t.runAsync(() => h.n.login(id: 'kim', password: 'pw'));
      expect(h.st.user.uuid, uuid, reason: '같은 아이디는 같은 UUID');
      expect(h.st.motivationQuote, '계정에서 쓴 문구');

      await t.runAsync(() => h.n.logout());
      expect(h.st.motivationQuote, '게스트에서 쓴 문구');
      await h.dispose();
    });

    test('오프라인 계정 UUID: 같은 아이디면 같고, 다른 아이디면 다름', () {
      expect(
        AuthApiService.offlineUuid('id', 'kim'),
        AuthApiService.offlineUuid('id', ' kim '),
      );
      expect(
        AuthApiService.offlineUuid('id', 'kim'),
        isNot(AuthApiService.offlineUuid('id', 'lee')),
      );
    });
  });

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
