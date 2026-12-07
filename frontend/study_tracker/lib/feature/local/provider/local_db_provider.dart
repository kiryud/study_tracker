import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../service/session_store.dart';
import '../service/sqlite_service.dart';

final sqliteServiceProvider = Provider<SqliteService>((ref) {
  final svc = SqliteService();
  ref.onDispose(svc.close);
  return svc;
});

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

/// 예시 데이터 파일. 출시할 때는 이 파일 내용을 `{}`로 비운다.
const appSeedAsset = 'assets/seed/app_state_seed.json';

/// 프로필 DB를 처음 열 때 넣을 예시 데이터(앱 상태 JSON). 읽지 못하면 빈 값.
final appSeedLoaderProvider = Provider<Future<Map<String, dynamic>> Function()>(
  (ref) => () async {
    try {
      // loadString은 결과를 캐시하고 큰 파일은 다른 isolate에서 풀어서,
      // 바이트를 직접 읽어 푼다(캐시 없음, 크기와 무관하게 같은 동작).
      final data = await rootBundle.load(appSeedAsset);
      final j = jsonDecode(
        utf8.decode(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        ),
      );
      return j is Map<String, dynamic> ? j : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  },
);
