// 앱 바깥(상태 표시줄 알림·홈 화면 위젯)과 오가는 길. Android만 쓴다.
//
// 네이티브(MainActivity.kt의 `study_tracker/platform`)가 하는 일:
// - 측정 알림: 포그라운드 서비스와 상태 표시줄 알림을 띄우고 내린다.
// - 복습 알림: 넘겨받은 목록대로 예약하고 그 시각에 알림을 띄운다.
// - 앱 엔진이 없을 때 생긴 일(알림의 종료, 위젯의 루틴 체크, 알림·위젯을
//   눌러 앱을 연 곳)을 받아 두었다가 [PlatformBridge.takeInbox]로 넘긴다.
// - 내보내기: 저장 위치 창을 띄워 고른 곳에 백업 파일을 쓴다.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/utils/app_clock.dart';

/// 앱 바깥에서 온 것 한 묶음
class PlatformInbox {
  const PlatformInbox({
    this.stop,
    this.aliveMeasureKey,
    this.routineChecks = const [],
    this.open,
  });

  static const empty = PlatformInbox();

  /// 상태 표시줄의 종료를 누른 때와 그 측정
  final MeasureStop? stop;

  /// 앱 엔진이 없는 동안에도 측정 알림을 띄우고 있던 측정(서비스가 살아 있음)
  final String? aliveMeasureKey;

  /// 위젯에서 체크한 것(누른 순서)
  final List<RoutineCheck> routineChecks;

  /// 알림·위젯을 눌러 앱을 연 곳
  final String? open;

  bool get isEmpty =>
      stop == null &&
      aliveMeasureKey == null &&
      routineChecks.isEmpty &&
      open == null;

  factory PlatformInbox.fromMap(Map<Object?, Object?> m) => PlatformInbox(
    stop: m['stop'] is Map
        ? MeasureStop.fromMap(Map<Object?, Object?>.from(m['stop'] as Map))
        : null,
    aliveMeasureKey: m['aliveKey'] as String?,
    routineChecks: [
      for (final e in (m['routineChecks'] as List?) ?? const [])
        RoutineCheck.fromMap(Map<Object?, Object?>.from(e as Map)),
    ],
    open: m['open'] as String?,
  );
}

/// 상태 표시줄의 종료: 어느 측정을 언제 멈췄는지
class MeasureStop {
  const MeasureStop({required this.key, required this.at});

  final String key;
  final ClockStamp at;

  factory MeasureStop.fromMap(Map<Object?, Object?> m) =>
      MeasureStop(key: m['key']! as String, at: clockStampFromPlatform(m));
}

/// 위젯의 루틴 체크 하나
class RoutineCheck {
  const RoutineCheck({
    required this.routineId,
    required this.done,
    required this.atMs,
  });

  final String routineId;
  final bool done;

  /// 누른 순간(벽시계). 그날(하루 시작 시각 기준)의 체크가 된다.
  final int atMs;

  factory RoutineCheck.fromMap(Map<Object?, Object?> m) => RoutineCheck(
    routineId: m['routineId']! as String,
    done: m['done']! as bool,
    atMs: (m['atMs']! as num).toInt(),
  );
}

/// 네이티브 시계 값(`ClockRead.kt`, `study_tracker/clock`의 read와 같은 꼴) → [ClockStamp]
ClockStamp clockStampFromPlatform(Map<Object?, Object?> m) => ClockStamp(
  wallMs: (m['wallMs']! as num).toInt(),
  monoMs: (m['monoMs']! as num).toInt(),
  boot: switch (m['bootKind']) {
    'bootWall' => BootId.bootWall((m['bootValue']! as num).toInt()),
    _ => BootId.exact('${m['bootValue']}'),
  },
);

abstract final class PlatformBridge {
  /// 테스트(`test/flutter_test_config.dart`)는 끈다.
  static bool enabled =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const channel = MethodChannel('study_tracker/platform');

  /// 받아 둔 것을 가져오고 비운다. 테스트는 이 함수를 바꿔 끼운다.
  static Future<PlatformInbox> Function() takeInbox = _takeInbox;

  static Future<PlatformInbox> _takeInbox() async {
    if (!enabled) return PlatformInbox.empty;
    final m = await _call<Map<Object?, Object?>>('takeInbox');
    return m == null ? PlatformInbox.empty : PlatformInbox.fromMap(m);
  }

  /// 측정 알림을 띄우거나 고친다([json]은 MeasureNotice). null이면 내린다.
  static Future<void> showMeasure(String? json) => json == null
      ? _call<void>('measureHide')
      : _call<void>('measureShow', {'spec': json});

  /// 복습 알림 예약을 [json](review_notices.dart의 목록)으로 통째로 바꾼다
  static Future<void> setReviewNotices(String json) =>
      _call<void>('reviewSet', {'list': json});

  /// 홈 화면 위젯 내용을 바꾼다
  static Future<void> updateWidgets(Map<String, Object?> payload) =>
      _call<void>('widgetsUpdate', {'payload': jsonEncode(payload)});

  /// 저장 위치 창(ACTION_CREATE_DOCUMENT)을 띄워 [text]를 [fileName]으로
  /// 저장한다. 사용자가 취소하면 false, 못 쓰면 예외(삼키지 않는다).
  static Future<bool> saveDocument(String fileName, String text) async =>
      await channel.invokeMethod<bool>('saveDocument', {
        'name': fileName,
        'text': text,
      }) ??
      false;

  static Future<T?> _call<T>(String method, [Object? args]) async {
    if (!enabled) return null;
    try {
      return await channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('PlatformBridge.$method: $e');
      return null;
    }
  }
}
