import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../app/config/api_host_url.dart';
import '../../../core/models/result.dart';
import '../../../models/domain_models.dart';
import '../../../models/sync_outcome.dart';

/// 로그인·가입 결과: 계정과 서버가 준 토큰. 서버가 토큰을 주지 않았으면 null
/// (예전에 서버 없이 만든 계정도 토큰이 없다).
typedef SignedIn = ({UserAccount account, String? token});

class AuthApiService {
  AuthApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _uuid = Uuid();

  /// 아이디로 정해지는 UUID(UUIDv5): 같은 아이디면 늘 같은 값이라 같은 프로필
  /// DB를 연다. 서버도 같은 값을 준다(backend/README.md). 서버 응답에 uuid가
  /// 없을 때와 소셜 로그인(아직 서버 없음)에 쓴다.
  static String offlineUuid(String kind, String id) =>
      _uuid.v5(Namespace.url.value, 'studytracker:$kind:${id.trim()}');

  Future<Result<SignedIn>> signup({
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
          .timeout(_authTimeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return Success((
          account: UserAccount(
            uuid: (body['uuid'] as String?) ?? offlineUuid('id', id),
            userId: id.trim(),
            nickname:
                (body['nick'] as String?) ??
                (nickname.trim().isEmpty ? id.trim() : nickname.trim()),
            email: email.trim(),
            isGuest: false,
          ),
          token: _tokenOf(body),
        ));
      }
      if (response.statusCode == 409) {
        return const Failure('이미 가입된 계정이에요.', statusCode: 409);
      }
      return Failure(_unreachableMessage, statusCode: response.statusCode);
    } catch (_) {
      return const Failure(_unreachableMessage);
    }
  }

  Future<Result<SignedIn>> login({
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
          .timeout(_authTimeout);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return Success((
          account: UserAccount(
            uuid: (body['uuid'] as String?) ?? offlineUuid('id', id),
            userId: id.trim(),
            nickname: (body['nick'] as String?) ?? id.trim(),
            isGuest: false,
          ),
          token: _tokenOf(body),
        ));
      }
      if (response.statusCode == 401) {
        return const Failure('아이디 또는 비밀번호가 일치하지 않아요.', statusCode: 401);
      }
      return Failure(_unreachableMessage, statusCode: response.statusCode);
    } catch (_) {
      return const Failure(_unreachableMessage);
    }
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

  /// 서버 동기화 약속(1.0: DB 통째로 올리고 내려받기, backend/README.md)
  /// - 주인은 로그인 토큰으로 정한다. 헤더 `Authorization: Bearer <token>`만
  ///   보내고 uuid는 보내지 않는다. 토큰이 없거나 틀리거나 만료되면 401.
  /// - 올리기: POST sync/upload {baseRevision, force, snapshot}
  ///   → 200 {revision}. 서버 판이 baseRevision과 다르면(force가 아니면) 409.
  /// - 내려받기: GET sync/download → 200 {revision, snapshot}, 없으면 404.
  /// [token]이 없으면 요청하지 않는다. 연결이 안 되거나 다른 응답이면
  /// [Failure](지어낸 성공 없음).
  Future<Result<UploadReply>> uploadSnapshot({
    required String? token,
    required int? baseRevision,
    required bool force,
    required Map<String, dynamic> snapshot,
  }) async {
    if (token == null || token.isEmpty) return _needLogin;
    try {
      final res = await _client
          .post(
            Uri.parse(ApiHostUrl.syncUploadUrl),
            headers: {'Content-Type': 'application/json', ..._bearer(token)},
            body: jsonEncode({
              'baseRevision': baseRevision,
              'force': force,
              'snapshot': snapshot,
            }),
          )
          .timeout(_syncTimeout);
      if (res.statusCode == 401) return _needLogin;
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
    required String? token,
  }) async {
    if (token == null || token.isEmpty) return _needLogin;
    try {
      final res = await _client
          .get(Uri.parse(ApiHostUrl.syncDownloadUrl), headers: _bearer(token))
          .timeout(_syncTimeout);
      if (res.statusCode == 401) return _needLogin;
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

  /// 가입·로그인 응답을 기다리는 시간
  static const _authTimeout = Duration(seconds: 10);

  /// 가입·로그인에서 서버에 닿지 못했거나(시간 초과·연결 오류) 약속에 없는
  /// 응답을 받았을 때(사용자 확정 문구, decisions.md 2026-12-16 로그인). 계정을
  /// 기기에서 지어내 들여보내지 않는다: 서버 없이 쓰는 길은 게스트다.
  static const _unreachableMessage = '서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.';

  static const _syncTimeout = Duration(seconds: 10);

  /// 토큰이 없거나 서버가 401로 답할 때(사용자 확정 문구, 2026-12-14)
  static const _needLogin = Failure<Never>(
    '로그인이 필요해요. 다시 로그인해 주세요.',
    statusCode: 401,
  );

  static Map<String, String> _bearer(String token) => {
    'Authorization': 'Bearer $token',
  };

  static String? _tokenOf(Map<String, dynamic> body) {
    final t = body['token'];
    return (t is String && t.isNotEmpty) ? t : null;
  }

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
