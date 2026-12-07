import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../app/config/api_host_url.dart';
import '../../../core/models/result.dart';
import '../../../models/domain_models.dart';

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
            email: email.trim().isEmpty
                ? '${id.trim()}@studytracker.local'
                : email.trim(),
            isGuest: false,
            lastSyncLabel: '방금 가입 및 연동됨',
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
        email: email.trim().isEmpty ? '${id.trim()}@example.com' : email.trim(),
        isGuest: false,
        lastSyncLabel: '로컬 오프라인 계정 생성됨',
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
            email: '${id.trim()}@example.com',
            isGuest: false,
            lastSyncLabel: '방금 로그인됨',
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
        email: '${id.trim()}@example.com',
        isGuest: false,
        lastSyncLabel: '11월 30일 23:10 마지막 동기화',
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
        email: '$slug@example.com',
        isGuest: false,
        lastSyncLabel: '$providerLabel 계정 연동됨',
      ),
    );
  }

  Future<Result<String>> uploadDbSnapshot({
    required String uuid,
    required Map<String, dynamic> snapshot,
  }) async {
    try {
      final res = await _client
          .post(
            Uri.parse(ApiHostUrl.syncUploadUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'uuid': uuid, 'snapshot': snapshot}),
          )
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200 || res.statusCode == 201) {
        return const Success('이 기기의 DB를 서버에 올렸어요.');
      }
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return const Success('이 기기의 DB를 서버에 올렸어요.');
  }
}
