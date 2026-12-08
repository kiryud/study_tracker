class TimerComputedView {
  const TimerComputedView({
    required this.elapsedSeconds,
    required this.displayClock,
    required this.fraction,
    required this.lap,
    required this.isBreak,
    required this.stars,
    required this.effectiveFocusMin,
    required this.effectiveBreakMin,
  });

  final double elapsedSeconds;
  final String displayClock;
  final double fraction;
  final int lap;
  final bool isBreak;
  final int stars;
  final int effectiveFocusMin;
  final int effectiveBreakMin;

  /// ver.1.0.1: 휴식 끔 한 바퀴 시간 = 집중 + 휴식 합산
  int get nonStopOneLapMinutes => effectiveFocusMin + effectiveBreakMin;
}
