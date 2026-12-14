import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/domain_models.dart';

/// 마지막으로 쓴 사용자. 프로필 DB 밖(기기 공용)에 둔다: 앱을 다시 켜면 이
/// 사용자의 프로필 DB를 연다. 없으면 게스트.
class SessionStore {
  static const _key = 'session:last_user';

  Future<UserAccount> lastUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return UserAccount.guest;
      return UserAccount.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return UserAccount.guest;
    }
  }

  Future<void> save(UserAccount user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(user.toJson()));
  }

  /// 서버가 준 로그인 토큰. 계정([UserAccount])·앱 상태와 따로 두어 프로필
  /// DB와 동기화 스냅샷에 들어가지 않는다. 서버 없이 만든 계정은 없음.
  static String _tokenKey(String uuid) => 'session:token:$uuid';

  Future<String?> tokenFor(String uuid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getString(_tokenKey(uuid));
      return (t == null || t.isEmpty) ? null : t;
    } catch (_) {
      return null;
    }
  }

  /// [token]이 null이면 지운다(서버 없이 들어온 계정, 로그아웃).
  Future<void> saveToken(String uuid, String? token) async {
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(_tokenKey(uuid));
    } else {
      await prefs.setString(_tokenKey(uuid), token);
    }
  }
}
