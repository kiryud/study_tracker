import 'app_clock.dart';

class StudyDateUtils {
  const StudyDateUtils._();

  /// 날짜 번호 0번 날(월요일). 날짜 번호를 세는 원점일 뿐 범위의 끝이 아니다:
  /// 그 앞은 음수, 뒤는 양수 번호로 끝없이 이어진다.
  static final DateTime epochMondayUtc = DateTime.utc(2024, 12, 30);

  /// 날짜 고르기 창이 [dayIndex] 앞뒤로 보여 주는 햇수. 창은 끝이 있어야
  /// 하므로 고르던 날을 가운데 두고 넉넉히 연다(앱 데이터 범위 제한 아님).
  static const int pickerSpanYears = 100;

  /// [dayIndex]를 가운데 둔 날짜 고르기 범위 (firstDate, lastDate)
  static (DateTime, DateTime) pickerBounds(int dayIndex) {
    final d = dateFromDayIndex(dayIndex);
    return (
      DateTime(d.year - pickerSpanYears, 1, 1),
      DateTime(d.year + pickerSpanYears, 12, 31),
    );
  }

  static const List<String> weekdaysKo = ['월', '화', '수', '목', '금', '토', '일'];

  static int dayIndexFromDate(DateTime date) {
    final normalized = DateTime.utc(date.year, date.month, date.day);
    return normalized.difference(epochMondayUtc).inDays;
  }

  static int dayIndexFromIso(String isoDate) {
    final parts = isoDate.split('-');
    final y = parts.length == 3 ? int.tryParse(parts[0]) : null;
    final m = parts.length == 3 ? int.tryParse(parts[1]) : null;
    final d = parts.length == 3 ? int.tryParse(parts[2]) : null;
    if (y == null || m == null || d == null) {
      throw FormatException('YYYY-MM-DD가 아님: $isoDate');
    }
    return dayIndexFromDate(DateTime.utc(y, m, d));
  }

  static DateTime dateFromDayIndex(int dayIndex) {
    return epochMondayUtc.add(Duration(days: dayIndex));
  }

  /// [dayIndex]가 속한 주의 첫날. [weekStart]는 주 시작 요일(0=월 … 6=일).
  static int weekStartOf(int dayIndex, int weekStart) =>
      dayIndex - (((dayIndex - weekStart) % 7) + 7) % 7;

  /// [weekStart](0=월 … 6=일)부터 시작하는 요일 글자 7개
  static List<String> weekdaysFrom(int weekStart) => [
    for (var k = 0; k < 7; k++) weekdaysKo[(weekStart + k) % 7],
  ];

  static String weekdayOf(int dayIndex) {
    final mod = ((dayIndex % 7) + 7) % 7;
    return weekdaysKo[mod];
  }

  static String formatMonthDayWeek(int dayIndex) {
    final d = dateFromDayIndex(dayIndex);
    return '${d.month}월 ${d.day}일(${weekdayOf(dayIndex)})';
  }

  static String formatMonthDay(int dayIndex) {
    final d = dateFromDayIndex(dayIndex);
    return '${d.month}월 ${d.day}일';
  }

  static String isoFromDayIndex(int dayIndex) {
    final d = dateFromDayIndex(dayIndex);
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// [epochMs] 순간의 기기 시간대 날짜·시각(필드만 담은 UTC 값)
  static DateTime localFieldsOf(int epochMs) =>
      DateTime.fromMillisecondsSinceEpoch(
        epochMs + AppClock.utcOffsetAt(epochMs).inMilliseconds,
        isUtc: true,
      );

  /// 기기 시간대의 날짜·시각 [local](필드만 담은 UTC 값)이 가리키는 순간.
  /// 시간대 차이는 그 순간 기준이라 두 번 맞춘다(일광 절약 시간 경계).
  static int epochMsOfLocal(DateTime local) {
    final wall = local.millisecondsSinceEpoch;
    final guess = wall - AppClock.utcOffsetAt(wall).inMilliseconds;
    return wall - AppClock.utcOffsetAt(guess).inMilliseconds;
  }

  /// 날짜 [dayIndex]의 0시부터 [minutes]분 뒤 순간(24시간을 넘으면 다음 날로)
  static int epochMsAt(int dayIndex, int minutes) => epochMsOfLocal(
    dateFromDayIndex(dayIndex).add(Duration(minutes: minutes)),
  );

  /// [epochMs] 순간의 기기 시간대 0시부터 지난 분
  static int minuteOfDayFromEpochMs(int epochMs) {
    final d = localFieldsOf(epochMs);
    return d.hour * 60 + d.minute;
  }

  /// 하루 시작 시각(예: '04:00')을 반영해 epoch(ms) 순간을 날짜 인덱스로.
  /// 기기 시간대의 시각에서 하루 시작만큼 앞당긴 날짜다.
  static int dayIndexFromEpochMs(int epochMs, {String dayStart = '00:00'}) {
    final local = localFieldsOf(epochMs);
    final shifted = local.subtract(
      Duration(minutes: parseMinutesOfDay(dayStart)),
    );
    return dayIndexFromDate(shifted);
  }

  static String formatHmFromEpochMs(int epochMs) =>
      formatMinutesOfDay(minuteOfDayFromEpochMs(epochMs));

  static String formatYmdWeekFromEpochMs(int epochMs) {
    final d = localFieldsOf(epochMs);
    const sunFirst = ['일', '월', '화', '수', '목', '금', '토'];
    final wd = sunFirst[d.weekday % 7];
    return '${d.month}월 ${d.day}일($wd)';
  }

  static const int minutesPerDay = 24 * 60;

  /// 저장된 시계 분 구간(0‥1440)의 길이(분). 끝이 시작보다 이르면 자정을
  /// 넘긴 구간이다(issues_1208 H-2).
  static int clockSpanMinutes(int startMin, int endMin) {
    assert(startMin >= 0 && startMin <= minutesPerDay);
    assert(endMin >= 0 && endMin <= minutesPerDay);
    final d = endMin - startMin;
    return d >= 0 ? d : d + minutesPerDay;
  }

  static String formatMinutesOfDay(int minutes) {
    final clamped = minutes.clamp(0, 24 * 60);
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static int parseMinutesOfDay(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.firstOrNull ?? '0') ?? 0;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return (h * 60 + m).clamp(0, 24 * 60);
  }

  static String formatDurationMinutes(num minutesNum) {
    final m = minutesNum.round();
    if (m >= 60) {
      final h = m ~/ 60;
      final rem = m % 60;
      return rem > 0 ? '$h시간 $rem분' : '$h시간';
    }
    return '$m분';
  }

  static String formatDurationSeconds(num secondsNum) {
    final m = (secondsNum / 60).round();
    return formatDurationMinutes(m);
  }

  static String formatClockSeconds(num secondsNum, {bool forceHours = false}) {
    final sec = secondsNum < 0 ? 0 : secondsNum.floor();
    final h = sec ~/ 3600;
    final m = (sec ~/ 60) % 60;
    final s = sec % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    if (forceHours || h > 0) {
      return '$h:$mm:$ss';
    }
    return '$mm:$ss';
  }

  static String formatCountdownClock(num secondsNum) {
    final sec = secondsNum < 0 ? 0 : secondsNum.ceil();
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
