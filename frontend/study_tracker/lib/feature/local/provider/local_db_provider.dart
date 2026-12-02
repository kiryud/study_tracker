import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../service/sqlite_service.dart';

final sqliteServiceProvider = Provider<SqliteService>((ref) {
  final svc = SqliteService();
  ref.onDispose(svc.close);
  return svc;
});
