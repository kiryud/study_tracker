import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../app/config/api_host_url.dart';
import '../../../core/models/result.dart';
import '../../../models/domain_models.dart';
import '../../../models/sync_outcome.dart';

class AuthApiService {
  AuthApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _uuid = Uuid();

  /// 서버 없이 만든 계정의 UUID: 같은 아이디면 늘 같은 값(UUIDv5)이라 같은
  /// 프로필 DB를 연다. 서버가 UUID를 주면 그 값을 쓴다.
  static String offlineUuid(String kind, String id) =>
      _uuid.v5(Namespace.url.value, 'studytracker:$kind:${id.trim()}');

  Future<Result<UserAccount>> signup({
    required String id,
    required String nickname,
    required String password,
    String email = '',
  }) async {
    if (id.trim().isEmpty || password.isEmpty) {
      return const Failure('아이디와 비밀번호를 적어 주세요.');
    }

    try {
      final response = await _client
          .post(
            Uri.parse(ApiHostUrl.signupUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'id': id.trim(),
              'nick': nickname.trim().isEmpty ? id.trim() : nickname.trim(),
              'pw': password,
            }),
          )
          .timeout(const Duration(seconds: 2));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return Success(
          UserAccount(
            uuid: (body['uuid'] as String?) ?? offlineUuid('id', id),
            userId: id.trim(),
            nickname:
                (body['nick'] as String?) ??
                (nickname.trim().isEmpty ? id.trim() : nickname.trim()),
            email: email.trim(),
            isGuest: false,
          ),
        );
      }
      if (response.statusCode == 409) {
        return const Failure('이미 가입된 계정이에요.', statusCode: 409);
      }
    } catch (_) {
      // 오프라인 우선(Offline-first) 환경 지원: 아이디로 만든 UUID로 즉시 동작 보장
    }

    return Success(
      UserAccount(
        uuid: offlineUuid('id', id),
        userId: id.trim(),
        nickname: nickname.trim().isEmpty ? id.trim() : nickname.trim(),
        email: email.trim(),
        isGuest: false,
      ),
    );
  }

  Future<Result<UserAccount>> login({
    required String id,
    required String password,
  }) async {
    if (id.trim().isEmpty || password.isEmpty) {
      return const Failure('아이디와 비밀번호를 적어 주세요.');
    }

    try {
      final response = await _client
          .post(
            Uri.parse(ApiHostUrl.loginUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'id': id.trim(), 'pw': password}),
          )
          .timeout(const Duration(seconds: 2));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return Success(
          UserAccount(
            uuid: (body['uuid'] as String?) ?? offlineUuid('id', id),
            userId: id.trim(),
            nickname: (body['nick'] as String?) ?? id.trim(),
            isGuest: false,
          ),
        );
      }
      if (response.statusCode == 401) {
        return const Failure('아이디 또는 비밀번호가 일치하지 않아요.', statusCode: 401);
      }
    } catch (_) {
      // 서버 미연결 환경에서도 오프라인 로그인 시뮬레이션 허용
    }

    return Success(
      UserAccount(
        uuid: offlineUuid('id', id),
        userId: id.trim(),
        nickname: id.trim(),
        isGuest: false,
      ),
    );
  }

  Future<Result<UserAccount>> socialLogin(String providerLabel) async {
    final slug = providerLabel.toLowerCase();
    return Success(
      UserAccount(
        uuid: offlineUuid('social', slug),
        userId: '${slug}_user',
        nickname: '$providerLabel 사용자',
        isGuest: false,
      ),
    );
  }

  /// 서버 동기화 약속(1.0: DB 통째로 올리고 내려받기)
  /// - 올리기: POST sync/upload {uuid, baseRevision, force, snapshot}
  ///   → 200·201 {revision}. 서버 판이 baseRevision과 다르면(force가 아니면) 409.
  /// - 내려받기: GET sync/download?uuid= → 200 {revision, snapshot}, 없으면 404.
  /// 연결이 안 되거나 다른 응답이면 [Failure](지어낸 성공 없음).
  Future<Result<UploadReply>> uploadSnapshot({
    required String uuid,
    required int? baseRevision,
    required bool force,
    required Map<String, dynamic> snapshot,
  }) async {
    try {
      final res = await _client
          .post(
            Uri.parse(ApiHostUrl.syncUploadUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'uuid': uuid,
              'baseRevision': baseRevision,
              'force': force,
              'snapshot': snapshot,
            }),
          )
          .timeout(_syncTimeout);
      if (res.statusCode == 409) return const Success(ServerAhead());
      if (res.statusCode == 200 || res.statusCode == 201) {
        final rev = _revisionOf(res.body);
        if (rev != null) return Success(Uploaded(rev));
        return const Failure('서버 응답을 읽지 못했어요.');
      }
      return Failure(
        '서버가 올리기를 받지 않았어요(${res.statusCode}).',
        statusCode: res.statusCode,
      );
    } catch (_) {
      return const Failure(_offlineMessage);
    }
  }

  /// 서버 저장본. 서버에 아직 없으면 Success(null)
  Future<Result<ServerSnapshot?>> downloadSnapshot({
    required String uuid,
  }) async {
    try {
      final res = await _client
          .get(
            Uri.parse(
              ApiHostUrl.syncDownloadUrl,
            ).replace(queryParameters: {'uuid': uuid}),
          )
          .timeout(_syncTimeout);
      if (res.statusCode == 404) return const Success(null);
      if (res.statusCode == 200) {
        final body = jsonDecode(utf8.decode(res.bodyBytes));
        final rev = body is Map ? body['revision'] : null;
        final snap = body is Map ? body['snapshot'] : null;
        if (rev is int && snap is Map<String, dynamic>) {
          return Success((revision: rev, snapshot: snap));
        }
        return const Failure('서버 응답을 읽지 못했어요.');
      }
      return Failure(
        '서버가 내려받기에 답하지 않았어요(${res.statusCode}).',
        statusCode: res.statusCode,
      );
    } catch (_) {
      return const Failure(_offlineMessage);
    }
  }

  static const _syncTimeout = Duration(seconds: 10);
  static const _offlineMessage = '서버에 연결하지 못했어요. 인터넷을 확인하고 다시 해 주세요.';

  static int? _revisionOf(String body) {
    try {
      final j = jsonDecode(body);
      final rev = j is Map ? j['revision'] : null;
      return rev is int ? rev : null;
    } catch (_) {
      return null;
    }
  }
}
