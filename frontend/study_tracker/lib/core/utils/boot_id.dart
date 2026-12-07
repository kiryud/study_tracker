/// 부팅 식별값. 같은 부팅에서 읽은 단조 시계 값끼리만 빼서 경과를 구한다.
///
/// - [BootId.exact]: 부팅마다 바뀌는 값을 OS가 준다(Android 부팅 횟수,
///   iOS·macOS 부팅 세션 UUID, 웹·그 밖은 이 실행에만 쓰는 값).
/// - [BootId.bootWall]: 부팅 시각(벽시계 − 부팅 뒤 경과)만 얻을 수 있다
///   (Windows). 벽시계가 조금 흔들려도 같은 부팅으로 보도록 [tolerance]
///   안이면 같다고 본다. 그보다 크게 바뀌면 다른 부팅으로 본다(단조 시계
///   대신 벽시계를 써서, 틀린 비교로 시간을 지어내지 않는다).
sealed class BootId {
  const BootId();

  const factory BootId.exact(String value) = ExactBootId;
  const factory BootId.bootWall(int wallMs) = BootWallId;

  static const tolerance = Duration(minutes: 1);

  bool sameBootAs(BootId other) => switch ((this, other)) {
    (ExactBootId a, ExactBootId b) => a.value == b.value,
    (BootWallId a, BootWallId b) =>
      (a.wallMs - b.wallMs).abs() <= tolerance.inMilliseconds,
    _ => false,
  };

  Map<String, dynamic> toJson();

  static BootId fromJson(Map<String, dynamic> j) => switch (j['kind']) {
    'bootWall' => BootId.bootWall(j['wallMs'] as int),
    _ => BootId.exact(j['value'] as String),
  };
}

final class ExactBootId extends BootId {
  const ExactBootId(this.value);
  final String value;

  @override
  Map<String, dynamic> toJson() => {'kind': 'exact', 'value': value};

  @override
  bool operator ==(Object other) =>
      other is ExactBootId && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class BootWallId extends BootId {
  const BootWallId(this.wallMs);
  final int wallMs;

  @override
  Map<String, dynamic> toJson() => {'kind': 'bootWall', 'wallMs': wallMs};

  @override
  bool operator ==(Object other) =>
      other is BootWallId && other.wallMs == wallMs;

  @override
  int get hashCode => wallMs.hashCode;
}
