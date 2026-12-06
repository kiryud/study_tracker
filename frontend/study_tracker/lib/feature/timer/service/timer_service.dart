import '../../../core/enum/app_enums.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../models/domain_models.dart';
import '../models/timer_state.dart';

class TimerService {
  const TimerService();

  /// ver.1.0.1 노드별 집중·휴식 시간 상속 해석:
  /// 1) 선택한 대상 노드(lane)에 직접 고친 값이 있으면 사용
  /// 2) 없으면 부모 영역(area) 루트 노드의 값 사용
  /// 3) 그래도 없으면 전체 설정 기본값(defaultFocus, defaultBreak) 사용
  (int focusMin, int breakMin, String inheritedFrom) resolveFocusBreak({
    required TrackerTarget? target,
    required List<LaneTarget> lanes,
    required Map<String, AreaRootTimer> areaTimers,
    required int defaultFocusMin,
    required int defaultBreakMin,
  }) {
    if (target?.laneId != null) {
      final lane = lanes.where((l) => l.id == target!.laneId).firstOrNull;
      if (lane != null) {
        if (lane.isTimerOverridden &&
            lane.customFocusMin != null &&
            lane.customBreakMin != null) {
          return (lane.customFocusMin!, lane.customBreakMin!, '이 대상 직접 설정');
        }
        final areaTimer = areaTimers[lane.area];
        if (areaTimer != null &&
            areaTimer.isOverridden &&
            areaTimer.focusMin != null &&
            areaTimer.breakMin != null) {
          return (areaTimer.focusMin!, areaTimer.breakMin!, '${lane.area} 영역 값 상속');
        }
      }
    } else if (target?.area != null) {
      final areaTimer = areaTimers[target!.area!];
      if (areaTimer != null &&
          areaTimer.isOverridden &&
          areaTimer.focusMin != null &&
          areaTimer.breakMin != null) {
        return (areaTimer.focusMin!, areaTimer.breakMin!, '${target.area} 영역 직접 설정');
      }
    }
    return (defaultFocusMin, defaultBreakMin, '전체 설정 기본값');
  }

  /// 화면에 그릴 값.
  /// - 스톱워치: 지난 시간을 숫자로.
  /// - 포모도로 칸: 원판과 카운트다운은 같은 시간 규격(사이클 | 무중단)이다.
  ///   원판은 [TimerComputedView.fraction]·바퀴·별로, 카운트다운은 지금 단계
  ///   (사이클: 집중 또는 휴식, 무중단: 한 바퀴)의 남은 시간을 숫자로 그린다.
  TimerComputedView computeView({
    required TimerKind kind,
    required PomodoroMode pomoMode,
    required ActiveTimerRun? run,
    required int nowMs,
    required int effectiveFocusMin,
    required int effectiveBreakMin,
  }) {
    final elapsed = run?.elapsedSecondsAt(nowMs) ?? 0.0;
    final pomoSec = effectiveFocusMin * 60.0;
    final brkSec = effectiveBreakMin * 60.0;

    if (kind == .stopwatch) {
      return TimerComputedView(
        elapsedSeconds: elapsed,
        displayClock: StudyDateUtils.formatClockSeconds(elapsed),
        fraction: 0.0,
        lap: 1,
        isBreak: false,
        stars: 0,
        effectiveFocusMin: effectiveFocusMin,
        effectiveBreakMin: effectiveBreakMin,
      );
    }

    final cycleSec = pomoSec + brkSec;
    if (pomoMode == .nonStop) {
      final lap = (elapsed / cycleSec).floor() + 1;
      final inLap = elapsed % cycleSec;
      return TimerComputedView(
        elapsedSeconds: elapsed,
        displayClock: StudyDateUtils.formatCountdownClock(cycleSec - inLap),
        fraction: inLap / cycleSec,
        lap: lap,
        isBreak: false,
        stars: (lap - 1).clamp(0, 24),
        effectiveFocusMin: effectiveFocusMin,
        effectiveBreakMin: effectiveBreakMin,
      );
    }
    final completedCycles = (elapsed / cycleSec).floor();
    final inCycle = elapsed % cycleSec;
    final inBreak = inCycle >= pomoSec;
    return TimerComputedView(
      elapsedSeconds: elapsed,
      displayClock: StudyDateUtils.formatCountdownClock(
        inBreak ? cycleSec - inCycle : pomoSec - inCycle,
      ),
      fraction: inBreak ? (inCycle - pomoSec) / brkSec : inCycle / pomoSec,
      lap: 1,
      isBreak: inBreak,
      stars: completedCycles.clamp(0, 24),
      effectiveFocusMin: effectiveFocusMin,
      effectiveBreakMin: effectiveBreakMin,
    );
  }
}
