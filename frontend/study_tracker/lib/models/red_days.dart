// 빨간 날 표시(issues_1208 L-2). ∞ 보기와 연·월·주·일·간트가 모두 이 규칙
// 하나로 날짜 글자를 빨갛게 칠한다.

/// 공휴일의 종류(공휴일 계산이 돌려주는 값). 대체공휴일을 따로 끌 수 있게
/// 원래 공휴일과 나눈다.
enum HolidayKind {
  /// 원래 공휴일(양력 고정·음력)
  holiday,

  /// 대체공휴일
  substitute,
}

/// 빨간 날로 칠할 날의 종류. 각각 따로 켜고 끈다.
class RedDaySettings {
  const RedDaySettings({
    this.saturday = false,
    this.sunday = true,
    this.holiday = true,
    this.substitute = true,
  });

  final bool saturday;
  final bool sunday;
  final bool holiday;

  /// 끄면 원래 공휴일만 빨갛게
  final bool substitute;

  /// 하루 번호 0은 월요일(StudyDateUtils.epochMondayUtc)
  static int weekdayIndexOf(int day) => day % 7;

  /// 요일(0=월 … 6=일)이 빨간 요일인가
  bool redWeekday(int weekdayIndex) =>
      (weekdayIndex == 5 && saturday) || (weekdayIndex == 6 && sunday);

  /// 하루 [day]가 빨간 날인가. [holidayKind]는 그날의 공휴일 종류(없으면 null).
  bool isRed(int day, HolidayKind? holidayKind) =>
      redWeekday(weekdayIndexOf(day)) ||
      switch (holidayKind) {
        HolidayKind.holiday => holiday,
        HolidayKind.substitute => substitute,
        null => false,
      };

  RedDaySettings copyWith({
    bool? saturday,
    bool? sunday,
    bool? holiday,
    bool? substitute,
  }) => RedDaySettings(
    saturday: saturday ?? this.saturday,
    sunday: sunday ?? this.sunday,
    holiday: holiday ?? this.holiday,
    substitute: substitute ?? this.substitute,
  );

  Map<String, dynamic> toJson() => {
    'saturday': saturday,
    'sunday': sunday,
    'holiday': holiday,
    'substitute': substitute,
  };

  factory RedDaySettings.fromJson(Map<String, dynamic> j) => RedDaySettings(
    saturday: j['saturday'] as bool,
    sunday: j['sunday'] as bool,
    holiday: j['holiday'] as bool,
    substitute: j['substitute'] as bool,
  );

  @override
  bool operator ==(Object other) =>
      other is RedDaySettings &&
      other.saturday == saturday &&
      other.sunday == sunday &&
      other.holiday == holiday &&
      other.substitute == substitute;

  @override
  int get hashCode => Object.hash(saturday, sunday, holiday, substitute);
}
