class StudyDateUtils {
  const StudyDateUtils._();

  /// 그리드 시작일: 2024-12-30 (월요일) ~ 2029-12-31 주간 (총 262주)
  static final DateTime epochMondayUtc = DateTime.utc(2024, 12, 30);
  static const int totalWeeks = 262;
  static const int baseOffsetDay = 679;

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

  /// 하루 시작 시각(예: '04:00')을 반영하여 epoch(ms) 타임스탬프를 날짜 인덱스로 변환
  static int dayIndexFromEpochMs(int epochMs, {String dayStart = '00:00'}) {
    final kstMs = epochMs + const Duration(hours: 9).inMilliseconds;
    final parts = dayStart.split(':');
    final shiftHours = int.tryParse(parts.firstOrNull ?? '0') ?? 0;
    final shiftMinutes = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final shiftedMs =
        kstMs -
        Duration(hours: shiftHours, minutes: shiftMinutes).inMilliseconds;
    return ((shiftedMs - epochMondayUtc.millisecondsSinceEpoch) /
            Duration.millisecondsPerDay)
        .floor();
  }

  static String formatHmFromEpochMs(int epochMs) {
    final d = DateTime.fromMillisecondsSinceEpoch(
      epochMs + const Duration(hours: 9).inMilliseconds,
      isUtc: true,
    );
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatYmdWeekFromEpochMs(int epochMs) {
    final d = DateTime.fromMillisecondsSinceEpoch(
      epochMs + const Duration(hours: 9).inMilliseconds,
      isUtc: true,
    );
    const sunFirst = ['일', '월', '화', '수', '목', '금', '토'];
    final wd = sunFirst[d.weekday % 7];
    return '${d.month}월 ${d.day}일($wd)';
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
