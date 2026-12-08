import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'boot_id.dart';

/// 플랫폼의 단조 시계. 네이티브 채널(`study_tracker/clock`의 `read`)에서
/// 단조 시계 값과 부팅 식별값을 받아 기준으로 삼고, 그 뒤는 Dart [Stopwatch]
/// 로 더한다. Stopwatch는 기기가 잠든 동안 멈출 수 있으므로 앱이 다시 앞으로
/// 오면 [sync]로 기준을 다시 받는다.
///
/// - Android: SystemClock.elapsedRealtime(), Settings.Global.BOOT_COUNT
/// - iOS·macOS: mach_continuous_time, sysctl kern.bootsessionuuid
/// - Windows: GetTickCount64, 부팅 시각(지금 − GetTickCount64)
/// - 웹·그 밖(채널 없음): 이 실행 안에서만 쓰는 Stopwatch와 실행마다 새 값.
///   이 실행이 끝나면 단조 시계를 이어 쓸 수 없다(새로고침 = 다른 부팅).
class MonotonicClock {
  MonotonicClock._();

  static final instance = MonotonicClock._();
  static const _channel = MethodChannel('study_tracker/clock');

  final Stopwatch _sinceSync = Stopwatch()..start();
  int _monoAtSync = 0;
  BootId _boot = BootId.exact('run-${_runToken()}');

  BootId get boot => _boot;

  int nowMs() => _monoAtSync + _sinceSync.elapsedMilliseconds;

  /// 네이티브 단조 시계로 기준을 다시 맞춘다. 채널이 없으면 그대로 둔다.
  Future<void> sync() async {
    if (kIsWeb) return;
    try {
      final r = await _channel.invokeMapMethod<String, Object?>('read');
      if (r == null) return;
      final mono = (r['monoMs'] as num).toInt();
      _boot = switch (r['bootKind']) {
        'bootWall' => BootId.bootWall((r['bootValue'] as num).toInt()),
        _ => BootId.exact('${r['bootValue']}'),
      };
      _monoAtSync = mono;
      _sinceSync
        ..reset()
        ..start();
    } on MissingPluginException {
      // 채널이 없는 플랫폼(Linux 등): 이 실행 안의 Stopwatch로 잰다
    } on PlatformException {
      // 읽지 못하면 지난 기준을 그대로 쓴다
    }
  }

  /// 이 실행의 식별값: 보안 난수 16바이트를 16진수로. 웹(JS)의 정수는
  /// 비트 연산이 32비트라 `1 << 32` 같은 상한을 쓰지 않고 바이트로 만든다.
  static String _runToken() {
    final r = math.Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}
