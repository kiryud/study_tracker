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
}
