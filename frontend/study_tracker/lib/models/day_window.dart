// 하루 = 하루 시작 시각부터 다음 날 같은 시각까지(issues_1208 H-2).
// 주·일 보기의 세로축, 지금 선, 블록 자리, 끌어 만들기가 모두 이 규칙 하나로
// 계산한다.
//
// 계획·기록은 (날짜, 시작 시각, 끝 시각)을 시계 분(0‥1440)으로 저장한다.
// 날짜는 그 하루(하루 시작 기준)이고, 하루 시작보다 이른 시각은 자정을 넘긴
// 뒤(다음 달력 날짜)다. 끝이 시작보다 이르면 자정을 넘긴 구간이다.
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';

const int minutesPerDay = StudyDateUtils.minutesPerDay;

/// 하루 [day]의 시간 창. 창 안 자리는 하루 시작부터 지난 분(0‥1440).
class DayWindow {
  DayWindow(this.day, this.startMin)
    : assert(startMin >= 0 && startMin < minutesPerDay);

  /// [st]가 그날 쓰던 하루 시작 시각으로
  factory DayWindow.of(AppState st, int day) => DayWindow(
    day,
    StudyDateUtils.parseMinutesOfDay(
      st.dayStartAt(StudyDateUtils.epochMsAt(day, minutesPerDay ~/ 2)),
    ),
  );

  final int day;

  /// 하루 시작 시각(시계 분)
  final int startMin;

  int get fromMs => StudyDateUtils.epochMsAt(day, startMin);
  int get toMs => StudyDateUtils.epochMsAt(day, startMin + minutesPerDay);

  /// 창 안 자리 [offset]의 순간
  int epochAt(int offset) => StudyDateUtils.epochMsAt(day, startMin + offset);

  /// 시계 분 [clock]이 창에서 놓이는 자리(0‥1439)
  int offsetOfClock(int clock) =>
      ((clock - startMin) % minutesPerDay + minutesPerDay) % minutesPerDay;

  /// 창 안 자리 → 시계 분(0‥1439). 창 끝(1440)은 다음 하루 시작 시각.
  int clockOfOffset(int offset) => (startMin + offset) % minutesPerDay;

  /// 창 안 자리 → 'HH:MM'. 하루 시작이 00:00이면 창 끝은 '24:00'.
  String formatOffset(int offset) => StudyDateUtils.formatMinutesOfDay(
    offset >= minutesPerDay && startMin == 0
        ? minutesPerDay
        : clockOfOffset(offset),
  );

  /// 저장된 시계 분 구간 → 창 안 구간(끝은 창 끝에서 자름)
  ({int s, int e}) spanOfClock(int startClock, int endClock) {
    final s = offsetOfClock(startClock);
    final e = s + StudyDateUtils.clockSpanMinutes(startClock, endClock);
    return (s: s, e: e > minutesPerDay ? minutesPerDay : e);
  }

  /// 순간 구간 → 이 하루에 놓을 창 안 구간. 창과 겹치지 않거나, 겹친 조각의
  /// 시작 순간이 다른 날([dayOf])이면 null. 하루 시작 시각을 바꾼 날에는 앞뒤
  /// 창이 겹칠 수 있는데, 같은 조각은 그 순간이 속한 날 한 곳에만 놓는다.
  ({int s, int e})? pieceOfEpoch(
    int fromEpochMs,
    int toEpochMs,
    int Function(int epochMs) dayOf,
  ) {
    final span = spanOfEpoch(fromEpochMs, toEpochMs);
    if (span == null) return null;
    final at = fromEpochMs > fromMs ? fromEpochMs : fromMs;
    return dayOf(at) == day ? span : null;
  }

  /// 순간 구간 → 창 안 구간(창과 겹치지 않으면 null)
  ({int s, int e})? spanOfEpoch(int fromEpochMs, int toEpochMs) {
    final a = fromMs, b = toMs;
    if (toEpochMs <= a || fromEpochMs >= b || toEpochMs <= fromEpochMs) {
      return null;
    }
    int off(int ms) => ((ms - a) / 60000).floor();
    return (
      s: fromEpochMs <= a ? 0 : off(fromEpochMs),
      e: toEpochMs >= b ? minutesPerDay : off(toEpochMs),
    );
  }

  /// 순간 [epochMs]가 창 안이면 그 자리(분, 소수 포함)
  double? offsetOfEpoch(int epochMs) {
    if (epochMs < fromMs || epochMs >= toMs) return null;
    return (epochMs - fromMs) / 60000;
  }
}
