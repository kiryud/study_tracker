import 'boot_id.dart';
import 'monotonic_clock.dart';

export 'boot_id.dart';

/// 시계를 한 번 읽은 값: 벽시계(epoch ms)·단조 시계(ms)·부팅 식별값
class ClockStamp {
  const ClockStamp({
    required this.wallMs,
    required this.monoMs,
    required this.boot,
  });

  final int wallMs;
  final int monoMs;
  final BootId boot;

  Map<String, dynamic> toJson() => {
    'wallMs': wallMs,
    'monoMs': monoMs,
    'boot': boot.toJson(),
  };

  factory ClockStamp.fromJson(Map<String, dynamic> j) => ClockStamp(
    wallMs: j['wallMs'] as int,
    monoMs: j['monoMs'] as int,
    boot: BootId.fromJson(Map<String, dynamic>.from(j['boot'] as Map)),
  );
}

/// 앱의 시계. 화면·로직은 DateTime.now() 대신 이것을 쓴다.
/// - [nowMs]: 벽시계. 기록에 남는 시각과 날짜 계산에 쓴다.
/// - [monoMs]: 단조 시계. 기기 시각을 바꿔도 변하지 않고 기기가 잠든 시간도
///   센다. 측정의 경과 시간은 이것으로 잰다(같은 부팅 안에서만 비교한다).
/// - [bootId]: 지금 부팅. 다른 부팅의 단조 시계 값은 비교하지 않는다.
///
/// - [utcOffsetAt]: 그 순간 기기 시간대의 UTC와의 차이(일광 절약 시간 포함).
///   시각을 날짜·시:분으로 바꿀 때 쓴다.
///
/// 테스트는 `test/flutter_test_config.dart`에서 모두 고정한다.
abstract final class AppClock {
  static int Function() nowMs = () => DateTime.now().millisecondsSinceEpoch;
  static Duration Function(int epochMs) utcOffsetAt = (ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms).timeZoneOffset;
  static int Function() monoMs = MonotonicClock.instance.nowMs;
  static BootId Function() bootId = () => MonotonicClock.instance.boot;

  static ClockStamp read() =>
      ClockStamp(wallMs: nowMs(), monoMs: monoMs(), boot: bootId());
}
