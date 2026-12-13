// 기능: 저장소: SharedPreferences 폴백(웹)
// 근거: 근거 못 찾음
// 옮기기 전: test/unit/storage_test.dart
//
// 옮기기 전 머리말:
// 감사 2단계: 저장소(SqliteService)·로그인 프로필 DB
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/feature/local/service/sqlite_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('#8 SharedPreferences 폴백(웹): 새로고침 뒤에도 내보내기·병합에 데이터', () {
    test('새 서비스(새로고침)로 내보내면 저장소의 칸이 모두 나옴', () async {
      SharedPreferences.setMockInitialValues({
        'db:guest.db:app_state_v1': '{"schemaVersion":9,"nodes":[]}',
        'db:guest.db:seed_applied': 'true',
        'db:user_a.db:app_state_v1': '{"other":true}',
      });
      final db = SqliteService();
      await db.openForUser(isGuest: true, uuid: 'guest');
      final snap = await db.exportFullSnapshot();
      expect(snap['collections'], {
        'app_state_v1': {'schemaVersion': 9, 'nodes': []},
        'seed_applied': true,
      });
    });

    test('새로고침 뒤 게스트 → 계정 병합: 게스트 데이터가 계정 DB로', () async {
      SharedPreferences.setMockInitialValues({
        'db:guest.db:app_state_v1': '{"schemaVersion":9,"motivationQuote":"g"}',
      });
      final db = SqliteService();
      await db.mergeGuestIntoUser('acc');
      expect(db.currentDbFileName, 'user_acc.db');
      expect(await db.loadCollection('app_state_v1'), {
        'schemaVersion': 9,
        'motivationQuote': 'g',
      });
    });
  });
}
