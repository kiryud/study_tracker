import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../models/app_state_migration.dart';
import '../../../core/utils/app_clock.dart';

/// 오프라인 우선(Offline-first) 로컬 SQLite 서비스
/// - 비로그인: guest.db
/// - 로그인 사용자: user_{UUIDv7}.db 파일 단위 격리
/// - 데스크톱 테스트/웹 등 네이티브 sqflite 미지원 환경에서는 SharedPreferences 폴백을 제공
class SqliteService {
  Database? _db;
  String _currentDbFileName = 'guest.db';
  final Map<String, Map<String, String>> _memoryStore = {};

  String get currentDbFileName => _currentDbFileName;

  static String dbFileNameForUser({
    required bool isGuest,
    required String uuid,
  }) {
    if (isGuest || uuid.isEmpty || uuid == 'guest') {
      return 'guest.db';
    }
    final sanitized = uuid.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'user_$sanitized.db';
  }

  Future<void> openForUser({
    required bool isGuest,
    required String uuid,
  }) async {
    final targetName = dbFileNameForUser(isGuest: isGuest, uuid: uuid);
    if (_db != null && _currentDbFileName == targetName) {
      return;
    }
    await close();
    _currentDbFileName = targetName;

    if (kIsWeb) return;
    try {
      final dbDir = await getDatabasesPath();
      final fullPath = p.join(dbDir, targetName);
      _db = await openDatabase(
        fullPath,
        version: dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (_) {
      // 단위/위젯 테스트 환경 등 네이티브 채널 미연결 시 메모리/SharedPreferences 폴백 사용
      _db = null;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_store (
        collection TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS db_snapshots (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  /// DB 버전. 1: 처음 / 2: 앱 상태 JSON에 1층 노드 트리(schemaVersion 2)
  static const dbVersion = 3;

  /// 앱 상태를 담는 칸 이름
  static const appStateCollection = 'app_state_v1';

  /// 이 프로필 DB에 예시 데이터를 넣었는지(또는 넣을 필요가 없었는지) 표시.
  /// 데이터 초기화 뒤에도 남겨서 예시를 다시 넣지 않는다.
  static const seedMarkerCollection = 'seed_applied';

  /// 지금 프로필 DB를 처음 열었으면(앱 상태도 표시도 없으면) [seed]를 앱 상태로
  /// 넣고 표시를 남긴다. [seed]가 비어 있으면 표시만 남긴다. 넣었으면 true.
  Future<bool> seedIfFresh(Map<String, dynamic> seed) async {
    if (await loadCollection(seedMarkerCollection) != null) return false;
    if (await loadCollection(appStateCollection) != null) {
      await saveCollection(seedMarkerCollection, true);
      return false;
    }
    if (seed.isNotEmpty) await saveCollection(appStateCollection, seed);
    await saveCollection(seedMarkerCollection, true);
    return seed.isNotEmpty;
  }

  /// 지금 프로필 DB의 앱 데이터와 스냅샷을 지운다. 예시 표시는 남긴다.
  Future<void> clearAppData() async {
    _memoryStore[_currentDbFileName]?.removeWhere(
      (k, _) => k != seedMarkerCollection,
    );
    if (_db != null) {
      try {
        await _db!.delete(
          'app_store',
          where: 'collection != ?',
          whereArgs: [seedMarkerCollection],
        );
        await _db!.delete('db_snapshots');
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = 'db:$_currentDbFileName:';
      for (final k in prefs.getKeys().toList()) {
        if (k.startsWith(prefix) && k != '$prefix$seedMarkerCollection') {
          await prefs.remove(k);
        }
      }
    } catch (_) {}
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _onCreate(db, newVersion);
    // 2: 1층 노드 트리, 3: 트래커 칸(포모도로 | 스톱워치 | 시험 | 기록)
    if (oldVersion < 3) {
      await migrateStoredAppState(
        read: () async {
          final rows = await db.query(
            'app_store',
            columns: ['payload'],
            where: 'collection = ?',
            whereArgs: [appStateCollection],
            limit: 1,
          );
          return rows.isEmpty ? null : rows.first['payload'] as String?;
        },
        write: (payload) => db.update(
          'app_store',
          {'payload': payload, 'updated_at': AppClock.nowMs()},
          where: 'collection = ?',
          whereArgs: [appStateCollection],
        ),
      );
    }
  }

  /// 저장된 앱 상태 JSON을 한 번 읽어 지금 형식으로 옮겨 다시 쓴다.
  /// 없거나 읽을 수 없으면 아무것도 하지 않는다. (onUpgrade에서 쓰며, DB 없이
  /// 시험할 수 있게 읽기·쓰기를 받는다.)
  static Future<void> migrateStoredAppState({
    required Future<String?> Function() read,
    required Future<void> Function(String payload) write,
  }) async {
    final raw = await read();
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return;
    final migrated = migrateAppStateJson(decoded);
    await write(jsonEncode(migrated));
  }

  Future<void> saveCollection(String collection, Object jsonEncodable) async {
    final encoded = jsonEncode(jsonEncodable);
    final now = AppClock.nowMs();

    final memBucket = _memoryStore.putIfAbsent(_currentDbFileName, () => {});
    memBucket[collection] = encoded;

    if (_db != null) {
      try {
        await _db!.insert('app_store', {
          'collection': collection,
          'payload': encoded,
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return;
      } catch (_) {}
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('db:$_currentDbFileName:$collection', encoded);
    } catch (_) {}
  }

  Future<dynamic> loadCollection(String collection) async {
    if (_db != null) {
      try {
        final rows = await _db!.query(
          'app_store',
          columns: ['payload'],
          where: 'collection = ?',
          whereArgs: [collection],
          limit: 1,
        );
        if (rows.isNotEmpty) {
          final raw = rows.first['payload'] as String?;
          if (raw != null && raw.isNotEmpty) {
            return jsonDecode(raw);
          }
        }
      } catch (_) {}
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('db:$_currentDbFileName:$collection');
      if (raw != null && raw.isNotEmpty) {
        return jsonDecode(raw);
      }
    } catch (_) {}

    final mem = _memoryStore[_currentDbFileName]?[collection];
    if (mem != null) return jsonDecode(mem);
    return null;
  }

  Future<Map<String, dynamic>> exportFullSnapshot() async {
    return {
      'dbFile': _currentDbFileName,
      'exportedAt': DateTime.fromMillisecondsSinceEpoch(
        AppClock.nowMs(),
      ).toIso8601String(),
      'collections': await _readAllCollections(),
    };
  }

  /// 지금 프로필 DB의 모든 칸. [loadCollection]과 같은 저장소 순서로 읽는다:
  /// SQLite가 열려 있으면 SQLite, 아니면 SharedPreferences(웹·테스트),
  /// 둘 다 못 쓰면 메모리.
  Future<Map<String, dynamic>> _readAllCollections() async {
    final out = <String, dynamic>{};
    if (_db != null) {
      try {
        for (final r in await _db!.query('app_store')) {
          out[r['collection'] as String] = jsonDecode(r['payload'] as String);
        }
        return out;
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = 'db:$_currentDbFileName:';
      for (final k in prefs.getKeys()) {
        if (!k.startsWith(prefix)) continue;
        final raw = prefs.getString(k);
        if (raw != null && raw.isNotEmpty) {
          out[k.substring(prefix.length)] = jsonDecode(raw);
        }
      }
      return out;
    } catch (_) {}
    for (final e in (_memoryStore[_currentDbFileName] ?? const {}).entries) {
      out[e.key] = jsonDecode(e.value);
    }
    return out;
  }

  Future<void> importFullSnapshot(Map<String, dynamic> snapshot) async {
    final collections = snapshot['collections'];
    if (collections is Map<String, dynamic>) {
      for (final entry in collections.entries) {
        await saveCollection(entry.key, entry.value);
      }
    }
  }

  /// 게스트(guest.db)로 쓰던 데이터를 로그인한 계정(user_{uuid}.db)으로 병합 이관
  Future<void> mergeGuestIntoUser(String userUuid) async {
    await openForUser(isGuest: true, uuid: 'guest');
    final guestSnapshot = await exportFullSnapshot();
    await openForUser(isGuest: false, uuid: userUuid);
    final existing = await loadCollection('app_state_v1');
    if (existing == null) {
      await importFullSnapshot(guestSnapshot);
    }
  }

  Future<void> close() async {
    if (_db != null) {
      try {
        await _db!.close();
      } catch (_) {}
      _db = null;
    }
  }
}
