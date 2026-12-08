// 템플릿 탭의 날짜 항목과 D-day(issues_1208 L-4, issues_1208b AT-2). 사용자가
// 직접 넣고, 달력에 색 점(날짜 항목)과 한 줄 글(D-day)로 보인다. 주말·공휴일
// 이라고 날짜를 미루지 않는다.
import '../core/utils/study_date_utils.dart';

/// 반복이 드는 달
enum RepeatMonths {
  /// 매년: 고른 달 하나
  yearly('yearly'),

  /// 매월
  monthly('monthly'),

  /// 고른 달들(예: 1·7월)
  months('months'),

  /// 시작 달부터 n개월마다(예: 3월부터 3개월마다 = 분기 마지막 달)
  everyN('everyN');

  const RepeatMonths(this.key);
  final String key;

  static RepeatMonths fromKey(String? k) =>
      values.firstWhere((v) => v.key == k, orElse: () => yearly);
}

/// 반복 규칙(issues_1208 L-4 반복 일정의 규칙 그대로). 어느 달의 며칠에 드는지.
class RepeatRule {
  RepeatRule({
    required this.repeat,
    this.monthList = const [],
    this.step = 1,
    this.startMonth = 1,
    required this.day,
    this.fromEnd = false,
  }) : assert(monthList.every((m) => m >= 1 && m <= 12)),
       assert(
         repeat != RepeatMonths.yearly || monthList.length == 1,
         '매년은 달 하나',
       ),
       assert(repeat != RepeatMonths.months || monthList.isNotEmpty),
       assert(step >= 1 && step <= 12),
       assert(startMonth >= 1 && startMonth <= 12),
       assert(fromEnd ? day >= 0 && day <= 27 : day >= 1 && day <= 31);

  final RepeatMonths repeat;

  /// yearly·months에서 고른 달(1–12)
  final List<int> monthList;

  /// everyN의 n
  final int step;

  /// everyN의 시작 달
  final int startMonth;

  /// [fromEnd]가 거짓이면 그달 [day]일(그 날이 없는 달은 건너뜀),
  /// 참이면 그달 마지막 날에서 [day]일 전(0 = 마지막 날)
  final int day;
  final bool fromEnd;

  bool _monthMatches(int m) => switch (repeat) {
    .yearly || .months => monthList.contains(m),
    .monthly => true,
    .everyN => (m - startMonth) % step == 0,
  };

  /// 하루 [dayIndex]에 드는가
  bool occursOn(int dayIndex) {
    final d = StudyDateUtils.dateFromDayIndex(dayIndex);
    if (!_monthMatches(d.month)) return false;
    if (!fromEnd) return d.day == day;
    final last = DateTime.utc(d.year, d.month + 1, 0).day;
    return d.day == last - day;
  }

  Map<String, dynamic> toJson() => {
    'repeat': repeat.key,
    'monthList': monthList,
    'step': step,
    'startMonth': startMonth,
    'day': day,
    'fromEnd': fromEnd,
  };

  factory RepeatRule.fromJson(Map<String, dynamic> j) => RepeatRule(
    repeat: RepeatMonths.fromKey(j['repeat'] as String?),
    monthList: [
      for (final m in (j['monthList'] as List?) ?? const []) m as int,
    ],
    step: (j['step'] as int?) ?? 1,
    startMonth: (j['startMonth'] as int?) ?? 1,
    day: j['day'] as int,
    fromEnd: (j['fromEnd'] as bool?) ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is RepeatRule &&
      other.repeat == repeat &&
      _listEq(other.monthList, monthList) &&
      other.step == step &&
      other.startMonth == startMonth &&
      other.day == day &&
      other.fromEnd == fromEnd;

  @override
  int get hashCode => Object.hash(
    repeat,
    Object.hashAll(monthList),
    step,
    startMonth,
    day,
    fromEnd,
  );
}

/// 날짜 항목이 드는 때. 반복 안 함(하루·기간, 또는 시각 있는 일시 범위)
/// 또는 반복(규칙 + 길이).
sealed class DateItemWhen {
  const DateItemWhen();

  Map<String, dynamic> toJson();

  static DateItemWhen fromJson(Map<String, dynamic> j) => switch (j['kind']) {
    'days' => OnceDays(j['startDay'] as int, j['endDay'] as int),
    'timed' => OnceTimed(j['startMs'] as int, j['endMs'] as int),
    'repeat' => Repeating(
      RepeatRule.fromJson(Map<String, dynamic>.from(j['rule'] as Map)),
      (j['spanDays'] as int?) ?? 1,
    ),
    final k => throw FormatException('날짜 항목 때 종류: $k'),
  };
}

/// 반복 안 함, 시각 없음: [startDay]~[endDay](하루면 같음)
final class OnceDays extends DateItemWhen {
  const OnceDays(this.startDay, this.endDay)
    : assert(endDay >= startDay, '끝날이 시작일보다 앞');

  final int startDay;
  final int endDay;

  @override
  Map<String, dynamic> toJson() => {
    'kind': 'days',
    'startDay': startDay,
    'endDay': endDay,
  };

  @override
  bool operator ==(Object other) =>
      other is OnceDays && other.startDay == startDay && other.endDay == endDay;

  @override
  int get hashCode => Object.hash(startDay, endDay);
}

/// 반복 안 함, 시각 있음: [startMs]~[endMs](epoch ms)
final class OnceTimed extends DateItemWhen {
  const OnceTimed(this.startMs, this.endMs)
    : assert(endMs > startMs, '끝이 시작보다 뒤여야 함');

  final int startMs;
  final int endMs;

  @override
  Map<String, dynamic> toJson() => {
    'kind': 'timed',
    'startMs': startMs,
    'endMs': endMs,
  };

  @override
  bool operator ==(Object other) =>
      other is OnceTimed && other.startMs == startMs && other.endMs == endMs;

  @override
  int get hashCode => Object.hash(startMs, endMs);
}

/// 반복: [rule]이 드는 날부터 [spanDays]일(1이면 하루)
final class Repeating extends DateItemWhen {
  const Repeating(this.rule, this.spanDays)
    : assert(spanDays >= 1, '길이는 하루 이상');

  final RepeatRule rule;
  final int spanDays;

  @override
  Map<String, dynamic> toJson() => {
    'kind': 'repeat',
    'rule': rule.toJson(),
    'spanDays': spanDays,
  };

  @override
  bool operator ==(Object other) =>
      other is Repeating && other.rule == rule && other.spanDays == spanDays;

  @override
  int get hashCode => Object.hash(rule, spanDays);
}

/// 날짜 항목 하나(기념일·이벤트·일정을 종류로 나누지 않음)
class DateItem {
  DateItem({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.when,
  }) : assert(name.trim().isNotEmpty);

  final String id;
  final String name;

  /// '#RRGGBB'(항목마다 다름, 안 고르면 자동 배정)
  final String colorHex;
  final DateItemWhen when;

  /// 하루 [day]에 드는가. [dayOf]는 일시 → 하루 번호(AppState.dayOf).
  /// 시각 있는 범위는 끝 순간이 아니라 그 바로 앞까지의 날에 든다.
  bool occursOn(int day, int Function(int epochMs) dayOf) => switch (when) {
    OnceDays(:final startDay, :final endDay) =>
      day >= startDay && day <= endDay,
    OnceTimed(:final startMs, :final endMs) =>
      day >= dayOf(startMs) && day <= dayOf(endMs - 1),
    Repeating(:final rule, :final spanDays) => [
      for (var k = 0; k < spanDays; k++) day - k,
    ].any(rule.occursOn),
  };

  DateItem copyWith({String? name, String? colorHex, DateItemWhen? when}) =>
      DateItem(
        id: id,
        name: name ?? this.name,
        colorHex: colorHex ?? this.colorHex,
        when: when ?? this.when,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'colorHex': colorHex,
    'when': when.toJson(),
  };

  factory DateItem.fromJson(Map<String, dynamic> j) => DateItem(
    id: j['id'] as String,
    name: j['name'] as String,
    colorHex: j['colorHex'] as String,
    when: DateItemWhen.fromJson(Map<String, dynamic>.from(j['when'] as Map)),
  );

  @override
  bool operator ==(Object other) =>
      other is DateItem &&
      other.id == id &&
      other.name == name &&
      other.colorHex == colorHex &&
      other.when == when;

  @override
  int get hashCode => Object.hash(id, name, colorHex, when);
}

/// D-day가 세는 방향
enum DDayCount {
  /// 그날까지 남은 날(D-n)
  before('before'),

  /// 그날부터 지난 날(D+n)
  after('after'),

  /// 두 방향 모두
  both('both');

  const DDayCount(this.key);
  final String key;

  bool get showsBefore => this != after;
  bool get showsAfter => this != before;

  static DDayCount fromKey(String? k) =>
      values.firstWhere((v) => v.key == k, orElse: () => both);
}

/// D-day 하나. 기준일 [count] 방향으로 [step]일마다 표시한다.
class DDay {
  DDay({
    required this.id,
    required this.name,
    required this.baseDay,
    required this.step,
    this.count = DDayCount.both,
  }) : assert(name.trim().isNotEmpty),
       assert(step >= 1);

  final String id;
  final String name;

  /// 기준 날짜(하루 번호)
  final int baseDay;

  /// 표시 간격 n(일): 전에는 D-n, D-2n …, 후에는 D+n, D+2n …
  final int step;

  /// 세는 방향
  final DDayCount count;

  /// 하루 [dayIndex]의 표시 글자(기준일은 'D-day'). 표시할 날이 아니면 null.
  String? countOn(int dayIndex) {
    final diff = dayIndex - baseDay;
    if (diff == 0) return 'D-day';
    if (diff % step != 0) return null;
    if (diff < 0) return count.showsBefore ? 'D-${-diff}' : null;
    return count.showsAfter ? 'D+$diff' : null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'baseDay': baseDay,
    'step': step,
    'count': count.key,
  };

  factory DDay.fromJson(Map<String, dynamic> j) => DDay(
    id: j['id'] as String,
    name: j['name'] as String,
    baseDay: j['baseDay'] as int,
    step: j['step'] as int,
    count: DDayCount.fromKey(j['count'] as String?),
  );

  @override
  bool operator ==(Object other) =>
      other is DDay &&
      other.id == id &&
      other.name == name &&
      other.baseDay == baseDay &&
      other.step == step &&
      other.count == count;

  @override
  int get hashCode => Object.hash(id, name, baseDay, step, count);
}

bool _listEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
