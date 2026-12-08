// 날짜 글자 색(issues_1208 L-2, issues_1208b AT-1). ∞ 보기·캘린더 연·월·주·일·
// 간트·일시 고르기 창·나에게 맞추기 미리보기가 모두 이 규칙 하나로 날짜 글자
// 색을 정한다. 토·일·공휴일·대체공휴일마다 [기본 색 | 직접 고른 색 | 미표기].

/// 공휴일의 종류(공휴일 계산이 돌려주는 값). 대체공휴일을 따로 정할 수 있게
/// 원래 공휴일과 나눈다.
enum HolidayKind {
  /// 원래 공휴일(양력 고정·음력)
  holiday,

  /// 대체공휴일
  substitute,
}

/// 날짜 색을 정하는 날의 종류
enum DaySlot { saturday, sunday, holiday, substitute }

/// 한 종류의 표시 방법
enum DayMarkMode {
  /// 기본 색(토요일 파랑, 나머지 빨강. 색 값은 테마)
  basic,

  /// 직접 고른 색([DayMark.hex])
  custom,

  /// 표시하지 않음
  none,
}

/// 한 종류의 표시 설정
class DayMark {
  const DayMark(this.mode, [this.hex])
    : assert(
        (mode == DayMarkMode.custom) == (hex != null),
        '직접 고른 색일 때만 색 값이 있음',
      );

  static const basic = DayMark(DayMarkMode.basic);
  static const none = DayMark(DayMarkMode.none);

  final DayMarkMode mode;

  /// '#RRGGBB'(직접 고른 색일 때만)
  final String? hex;

  bool get shown => mode != DayMarkMode.none;

  Map<String, dynamic> toJson() => {'mode': mode.name, 'hex': ?hex};

  factory DayMark.fromJson(Map<String, dynamic> j) => DayMark(
    DayMarkMode.values.byName(j['mode'] as String),
    j['hex'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is DayMark && other.mode == mode && other.hex == hex;

  @override
  int get hashCode => Object.hash(mode, hex);
}

/// 어떤 날의 글자 색을 정한 종류와 그 설정
typedef DayMarkOf = ({DaySlot slot, DayMark mark});

/// 토·일·공휴일·대체공휴일 표시 설정
class RedDaySettings {
  const RedDaySettings({
    this.saturday = DayMark.none,
    this.sunday = DayMark.basic,
    this.holiday = DayMark.basic,
    this.substitute = DayMark.basic,
  });

  final DayMark saturday;
  final DayMark sunday;
  final DayMark holiday;
  final DayMark substitute;

  DayMark of(DaySlot slot) => switch (slot) {
    DaySlot.saturday => saturday,
    DaySlot.sunday => sunday,
    DaySlot.holiday => holiday,
    DaySlot.substitute => substitute,
  };

  RedDaySettings withSlot(DaySlot slot, DayMark mark) => RedDaySettings(
    saturday: slot == DaySlot.saturday ? mark : saturday,
    sunday: slot == DaySlot.sunday ? mark : sunday,
    holiday: slot == DaySlot.holiday ? mark : holiday,
    substitute: slot == DaySlot.substitute ? mark : substitute,
  );

  /// 하루 번호 0은 월요일(StudyDateUtils.epochMondayUtc)
  static int weekdayIndexOf(int day) => day % 7;

  /// 요일(0=월 … 6=일)의 표시. 없으면 null.
  DayMarkOf? weekdayMarkOf(int weekdayIndex) {
    final slot = switch (weekdayIndex) {
      5 => DaySlot.saturday,
      6 => DaySlot.sunday,
      _ => null,
    };
    if (slot == null || !of(slot).shown) return null;
    return (slot: slot, mark: of(slot));
  }

  /// 하루 [day]의 표시. [holidayKind]는 그날의 공휴일 종류(없으면 null).
  /// 공휴일·대체공휴일 표시가 요일 표시보다 먼저다.
  DayMarkOf? markOf(int day, HolidayKind? holidayKind) {
    final h = switch (holidayKind) {
      HolidayKind.holiday => DaySlot.holiday,
      HolidayKind.substitute => DaySlot.substitute,
      null => null,
    };
    if (h != null && of(h).shown) return (slot: h, mark: of(h));
    return weekdayMarkOf(weekdayIndexOf(day));
  }

  Map<String, dynamic> toJson() => {
    for (final s in DaySlot.values) s.name: of(s).toJson(),
  };

  factory RedDaySettings.fromJson(Map<String, dynamic> j) {
    DayMark m(DaySlot s) => switch (j[s.name]) {
      final Map v => DayMark.fromJson(Map<String, dynamic>.from(v)),
      _ => const RedDaySettings().of(s),
    };
    return RedDaySettings(
      saturday: m(DaySlot.saturday),
      sunday: m(DaySlot.sunday),
      holiday: m(DaySlot.holiday),
      substitute: m(DaySlot.substitute),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RedDaySettings &&
      DaySlot.values.every((s) => other.of(s) == of(s));

  @override
  int get hashCode => Object.hashAll([for (final s in DaySlot.values) of(s)]);
}
