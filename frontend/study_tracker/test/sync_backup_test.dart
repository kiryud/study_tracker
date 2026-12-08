import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/service/backup_file_service.dart';
import 'package:study_tracker/feature/remote/provider/auth_provider.dart';
import 'package:study_tracker/feature/remote/service/auth_api_service.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/sync_outcome.dart';

import 'helpers/app_harness.dart';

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
  group('동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만', () {
    testWidgets('서버에 연결 못 하면 실패를 알리고 아무것도 바꾸지 않음', (t) async {
      final server = FakeSyncServer()..down = true;
      final h = await loggedIn(t, server);
      final before = h.st.user;
      final up = await h.n.uploadToServer();
      expect(up, isA<SyncFailed>());
      expect((up as SyncFailed).message, contains('연결하지 못했어요'));
      expect(await h.n.downloadFromServer(), isA<SyncFailed>());
      expect(h.st.user.lastSyncMs, before.lastSyncMs);
      expect(h.st.user.syncRevision, isNull);
      await h.dispose();
    });

    testWidgets('서버가 비었으면: 내려받기는 실패(없음), 올리면 판 1과 지문을 남김', (t) async {
      final server = FakeSyncServer();
      final h = await loggedIn(t, server);
      final down = await h.n.downloadFromServer();
      expect((down as SyncFailed).message, contains('저장본이 없어요'));
      expect(await h.n.uploadToServer(), isA<SyncDone>());
      expect(server.uploads, 1);
      expect(h.st.user.syncRevision, 1);
      expect(h.st.user.lastSyncMs, isNotNull);
      expect(h.n.changedSinceSync, isFalse);
      // 서버 저장본은 이 기기의 앱 데이터
      final serverNodes =
          (server.snapshot!['collections'] as Map)['app_state_v1']['nodes']
              as List;
      expect(serverNodes.length, h.st.nodes.length);
      await h.dispose();
    });

    testWidgets('같은 판이면 내려받아도 그대로, 창 없음', (t) async {
      final server = FakeSyncServer();
      final h = await loggedIn(t, server);
      await h.n.uploadToServer();
      final out = await h.n.downloadFromServer();
      expect((out as SyncDone).message, contains('바뀐 것이 없어요'));
      await h.dispose();
    });

    testWidgets('다른 기기만 바꿨으면 충돌 없이 서버 것으로', (t) async {
      final server = FakeSyncServer();
      final h = await loggedIn(t, server);
      await h.n.uploadToServer();
      server.otherDeviceUploads((j) => j['motivationQuote'] = '다른 기기에서 고친 문구');
      final out = await h.n.downloadFromServer();
      expect(out, isA<SyncDone>());
      expect(h.st.motivationQuote, '다른 기기에서 고친 문구');
      expect(h.st.user.syncRevision, 2);
      expect(h.st.user.isGuest, isFalse, reason: '계정은 그대로');
      expect(h.n.changedSinceSync, isFalse);
      await h.dispose();
    });

    testWidgets('이 기기만 바꿨으면 올리기는 바로, 내려받기는 새 것 없음', (t) async {
      final server = FakeSyncServer();
      final h = await loggedIn(t, server);
      await h.n.uploadToServer();
      h.n.addNode(name: '이 기기 새 영역');
      expect(h.n.changedSinceSync, isTrue);
      expect(await h.n.downloadFromServer(), isA<SyncDone>());
      expect(h.st.tree.roots.any((n) => n.name == '이 기기 새 영역'), isTrue);
      expect(await h.n.uploadToServer(), isA<SyncDone>());
      expect(server.revision, 2);
      await h.dispose();
    });

    testWidgets('양쪽이 다 바뀌면 충돌 → 서버 것 쓰기 / 이 기기 것 쓰기', (t) async {
      final server = FakeSyncServer();
      final h = await loggedIn(t, server);
      await h.n.uploadToServer();
      server.otherDeviceUploads((j) => j['motivationQuote'] = '서버 문구');
      h.n.addNode(name: '이 기기 새 영역');
      expect(await h.n.downloadFromServer(), isA<SyncConflict>());
      expect(await h.n.uploadToServer(), isA<SyncConflict>());
      expect(server.revision, 2, reason: '충돌이면 서버를 덮지 않음');

      // 이 기기 것 쓰기
      expect(await h.n.uploadToServer(force: true), isA<SyncDone>());
      expect(server.revision, 3);
      final quote =
          (server.snapshot!['collections']
              as Map)['app_state_v1']['motivationQuote'];
      expect(quote, isNot('서버 문구'));

      // 다시 양쪽이 바뀌고 서버 것 쓰기
      server.otherDeviceUploads((j) => j['motivationQuote'] = '서버 문구 2');
      h.n.addNode(name: '또 다른 영역');
      expect(await h.n.downloadFromServer(), isA<SyncConflict>());
      expect(await h.n.downloadFromServer(force: true), isA<SyncDone>());
      expect(h.st.motivationQuote, '서버 문구 2');
      expect(h.st.tree.roots.any((n) => n.name == '또 다른 영역'), isFalse);
      await h.dispose();
    });

    testWidgets('화면: 충돌 아닐 때는 창 없이 한 줄, 충돌이면 창에서 고름', (t) async {
      final server = FakeSyncServer();
      final h = await loggedIn(t, server);
      appRouter.push(AppPage.syncPage.path);
      await AppHarness.settle(t);

      await t.tap(find.text('올리기'));
      await AppHarness.settle(t);
      expect(find.text('어느 쪽을 쓸까요?'), findsNothing);
      expect(find.text('이 기기의 데이터를 서버에 올렸어요.'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));

      server.otherDeviceUploads((j) => j['motivationQuote'] = '서버 문구');
      h.n.addNode(name: '이 기기 새 영역');
      await t.tap(find.text('내려받기'));
      await AppHarness.settle(t);
      expect(find.text('어느 쪽을 쓸까요?'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('sync_use_device')));
      await AppHarness.settle(t);
      expect(find.text('어느 쪽을 쓸까요?'), findsNothing);
      expect(server.revision, 3);
      expect(h.st.tree.roots.any((n) => n.name == '이 기기 새 영역'), isTrue);
      await t.pump(const Duration(seconds: 5));
      await h.dispose();
    });
  });

  group('백업: 파일로 내보내고, 고른 파일로 가져오기', () {
    testWidgets('내보낸 파일을 가져오면 그때 데이터로 돌아감(확인 창을 거쳐)', (t) async {
      final files = FakeBackupFiles();
      final h = await AppHarness.launch(
        t,
        overrides: [
          ...AppHarness.offlineServer,
          backupFileServiceProvider.overrideWithValue(files),
        ],
      );
      final nodesBefore = h.st.nodes.length;
      appRouter.push(AppPage.syncPage.path);
      await AppHarness.settle(t);
      await t.tap(find.text('내보내기'));
      await AppHarness.settle(t);
      expect(files.saved, isNotNull);
      expect(files.savedName, endsWith('.json'));
      await t.pump(const Duration(seconds: 5));

      h.n.addNode(name: '나중에 만든 영역');
      expect(h.st.nodes.length, nodesBefore + 1);

      files.toPick = files.saved;
      await t.tap(find.text('가져오기'));
      await AppHarness.settle(t);
      expect(find.text('백업 파일로 바꿀까요?'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('import_confirm')));
      await AppHarness.settle(t);
      expect(h.st.nodes.length, nodesBefore);
      expect(find.text('백업 파일로 바꿨어요.'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await h.dispose();
    });

    testWidgets('백업이 아닌 파일은 거절하고 데이터는 그대로', (t) async {
      final h = await AppHarness.launch(t);
      final before = h.st.nodes.length;
      expect(await h.n.importBackup('{"hello": 1}'), contains('백업 파일이 아니에요'));
      expect(await h.n.importBackup('not json'), contains('백업 파일이 아니에요'));
      expect(h.st.nodes.length, before);
      await h.dispose();
    });
  });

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
