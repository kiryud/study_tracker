import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 백업 파일 쓰기·고르기. 기기에서는 저장 위치·파일 고르기 창, 웹에서는
/// 내려받기와 파일 고르기.
class BackupFileService {
  const BackupFileService();

  static const _jsonType = XTypeGroup(
    label: '백업',
    extensions: ['json'],
    mimeTypes: ['application/json'],
    uniformTypeIdentifiers: ['public.json'],
  );

  /// [fileName]으로 [text]를 저장. 사용자가 취소하면 false.
  Future<bool> save(String fileName, String text) async {
    final file = XFile.fromData(
      Uint8List.fromList(utf8.encode(text)),
      name: fileName,
      mimeType: 'application/json',
    );
    if (kIsWeb) {
      await file.saveTo(fileName); // 웹: 브라우저 내려받기
      return true;
    }
    final loc = await getSaveLocation(
      suggestedName: fileName,
      acceptedTypeGroups: const [_jsonType],
    );
    if (loc == null) return false;
    await file.saveTo(loc.path);
    return true;
  }

  /// 고른 백업 파일의 글자. 사용자가 취소하면 null.
  Future<String?> pickText() async {
    final file = await openFile(acceptedTypeGroups: const [_jsonType]);
    return file?.readAsString();
  }
}

final backupFileServiceProvider = Provider<BackupFileService>(
  (ref) => const BackupFileService(),
);
