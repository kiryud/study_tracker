// 반복 일정과 D-day(issues_1208 L-4). 사용자가 직접 넣고, 캘린더 날짜 칸에
// 한 줄 표시로 보인다. 주말·공휴일이라고 날짜를 미루지 않는다.
import '../core/utils/study_date_utils.dart';

/// 반복 일정이 드는 달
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

/// 반복 일정 하나
class RecurringEvent {
  RecurringEvent({
    required this.id,
    required this.name,
    required this.repeat,
    this.monthList = const [],
    this.step = 1,
    this.startMonth = 1,
    required this.day,
    this.fromEnd = false,
  }) : assert(name.trim().isNotEmpty),
       assert(monthList.every((m) => m >= 1 && m <= 12)),
       assert(
         repeat != RepeatMonths.yearly || monthList.length == 1,
         '매년은 달 하나',
       ),
       assert(repeat != RepeatMonths.months || monthList.isNotEmpty),
       assert(step >= 1 && step <= 12),
       assert(startMonth >= 1 && startMonth <= 12),
       assert(fromEnd ? day >= 0 && day <= 27 : day >= 1 && day <= 31);

  final String id;
  final String name;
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

  RecurringEvent copyWith({
    String? name,
    RepeatMonths? repeat,
    List<int>? monthList,
    int? step,
    int? startMonth,
    int? day,
    bool? fromEnd,
  }) => RecurringEvent(
    id: id,
    name: name ?? this.name,
    repeat: repeat ?? this.repeat,
    monthList: monthList ?? this.monthList,
    step: step ?? this.step,
    startMonth: startMonth ?? this.startMonth,
    day: day ?? this.day,
    fromEnd: fromEnd ?? this.fromEnd,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'repeat': repeat.key,
    'monthList': monthList,
    'step': step,
    'startMonth': startMonth,
    'day': day,
    'fromEnd': fromEnd,
  };

  factory RecurringEvent.fromJson(Map<String, dynamic> j) => RecurringEvent(
    id: j['id'] as String,
    name: j['name'] as String,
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
      other is RecurringEvent &&
      other.id == id &&
      other.name == name &&
      other.repeat == repeat &&
      _listEq(other.monthList, monthList) &&
      other.step == step &&
      other.startMonth == startMonth &&
      other.day == day &&
      other.fromEnd == fromEnd;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    repeat,
    Object.hashAll(monthList),
    step,
    startMonth,
    day,
    fromEnd,
  );
}

/// D-day 하나. 기준일 전후로 [step]일마다 표시한다.
class DDay {
  DDay({
    required this.id,
    required this.name,
    required this.baseDay,
    required this.step,
  }) : assert(name.trim().isNotEmpty),
       assert(step >= 1);

  final String id;
  final String name;

  /// 기준 날짜(하루 번호)
  final int baseDay;

  /// 표시 간격 n(일): 전에는 D-n, D-2n …, 후에는 +n, +2n …
  final int step;

  /// 하루 [dayIndex]의 표시 글자(기준일은 'D-day'). 표시할 날이 아니면 null.
  String? countOn(int dayIndex) {
    final diff = dayIndex - baseDay;
    if (diff == 0) return 'D-day';
    if (diff % step != 0) return null;
    return diff < 0 ? 'D-${-diff}' : '+$diff';
  }

  DDay copyWith({String? name, int? baseDay, int? step}) => DDay(
    id: id,
    name: name ?? this.name,
    baseDay: baseDay ?? this.baseDay,
    step: step ?? this.step,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'baseDay': baseDay,
    'step': step,
  };

  factory DDay.fromJson(Map<String, dynamic> j) => DDay(
    id: j['id'] as String,
    name: j['name'] as String,
    baseDay: j['baseDay'] as int,
    step: j['step'] as int,
  );

  @override
  bool operator ==(Object other) =>
      other is DDay &&
      other.id == id &&
      other.name == name &&
      other.baseDay == baseDay &&
      other.step == step;

  @override
  int get hashCode => Object.hash(id, name, baseDay, step);
}

bool _listEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 하루의 표시 글자 목록: D-day 먼저('D-30 수능'), 그다음 반복 일정 이름
List<String> calendarMarksOn(
  int day,
  List<DDay> ddays,
  List<RecurringEvent> events,
) => [
  for (final d in ddays)
    if (d.countOn(day) case final count?) '$count ${d.name}',
  for (final e in events)
    if (e.occursOn(day)) e.name,
];
