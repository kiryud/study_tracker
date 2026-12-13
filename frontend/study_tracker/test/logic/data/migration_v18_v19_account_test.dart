// 기능: 저장 형식 v18 → v19: 계정의 서버 판·지문
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:690
// 옮기기 전: test/sync_backup_test.dart
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:study_tracker/feature/local/service/backup_file_service.dart';
import 'package:study_tracker/feature/remote/provider/auth_provider.dart';
import 'package:study_tracker/feature/remote/service/auth_api_service.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';

import '../../helpers/app_harness.dart';

/// 약속대로 답하는 메모리 서버(동기화만. 로그인은 503 → 오프라인 로그인)
class FakeSyncServer {
  int? revision;
  Map<String, dynamic>? snapshot;
  int uploads = 0;
  bool down = false;

  late final client = MockClient((req) async {
    if (down) throw http.ClientException('offline');
    if (req.url.path.endsWith('/sync/upload')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      if (body['force'] != true && body['baseRevision'] != revision) {
        return http.Response(jsonEncode({'revision': revision}), 409);
      }
      uploads++;
      revision = (revision ?? 0) + 1;
      snapshot = body['snapshot'] as Map<String, dynamic>;
      return http.Response(jsonEncode({'revision': revision}), 200);
    }
    if (req.url.path.endsWith('/sync/download')) {
      if (snapshot == null) return http.Response('', 404);
      return http.Response.bytes(
        utf8.encode(jsonEncode({'revision': revision, 'snapshot': snapshot})),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return http.Response('', 503);
  });

  /// 다른 기기가 앱 데이터의 [mutate]를 바꿔 올림
  void otherDeviceUploads(void Function(Map<String, dynamic> appState) mutate) {
    final snap = jsonDecode(jsonEncode(snapshot)) as Map<String, dynamic>;
    mutate((snap['collections'] as Map<String, dynamic>)['app_state_v1']);
    snapshot = snap;
    revision = revision! + 1;
  }

  List<Override> get overrides => [
    authApiServiceProvider.overrideWithValue(AuthApiService(client: client)),
  ];
}

class FakeBackupFiles extends BackupFileService {
  String? saved;
  String? savedName;
  String? toPick;

  @override
  Future<bool> save(String fileName, String text) async {
    savedName = fileName;
    saved = text;
    return true;
  }

  @override
  Future<String?> pickText() async => toPick;
}

Future<AppHarness> loggedIn(WidgetTester t, FakeSyncServer server) async {
  final h = await AppHarness.launch(t, overrides: server.overrides);
  await h.n.login(id: 'sync_tester', password: 'pw');
  await AppHarness.settle(t);
  expect(h.st.user.isGuest, isFalse);
  return h;
}

void main() {
  test('v18 → v19: 계정의 서버 판·지문은 비어 있고 마지막 동기화 때는 남음', () {
    final j = migrateAppStateJson({
      'schemaVersion': 18,
      'user': {
        'uuid': 'u',
        'userId': 'a',
        'nickname': 'a',
        'isGuest': false,
        'lastSyncMs': 123,
      },
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j['user']['lastSyncMs'], 123);
    expect((j['user'] as Map).containsKey('syncRevision'), isFalse);
  });
}
