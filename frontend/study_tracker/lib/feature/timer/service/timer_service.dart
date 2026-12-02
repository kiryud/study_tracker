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

  TimerComputedView computeView({
    required TimerMethod method,
    required PomodoroMode pomoMode,
    required int countdownMinutes,
    required ActiveTimerRun? run,
    required int nowMs,
    required int effectiveFocusMin,
    required int effectiveBreakMin,
  }) {
    final elapsed = run?.elapsedSecondsAt(nowMs) ?? 0.0;
    final pomoSec = effectiveFocusMin * 60.0;
    final brkSec = effectiveBreakMin * 60.0;

    if (method == .pomo) {
      if (pomoMode == .nonStop) {
        final oneLapSec = pomoSec + brkSec;
        final lap = (elapsed / oneLapSec).floor() + 1;
        final frac = (elapsed % oneLapSec) / oneLapSec;
        final stars = (lap - 1).clamp(0, 24);
        return TimerComputedView(
          elapsedSeconds: elapsed,
          displayClock: '',
          fraction: frac,
          lap: lap,
          isBreak: false,
          stars: stars,
          effectiveFocusMin: effectiveFocusMin,
          effectiveBreakMin: effectiveBreakMin,
        );
      } else {
        final cycleSec = pomoSec + brkSec;
        final completedCycles = (elapsed / cycleSec).floor();
        final remInCycle = elapsed % cycleSec;
        final inBreak = remInCycle >= pomoSec;
        final frac = inBreak
            ? (remInCycle - pomoSec) / brkSec
            : remInCycle / pomoSec;
        return TimerComputedView(
          elapsedSeconds: elapsed,
          displayClock: '',
          fraction: frac,
          lap: 1,
          isBreak: inBreak,
          stars: completedCycles.clamp(0, 24),
          effectiveFocusMin: effectiveFocusMin,
          effectiveBreakMin: effectiveBreakMin,
        );
      }
    } else if (method == .down) {
      final totalSec = countdownMinutes * 60.0;
      final remaining = (totalSec - elapsed).clamp(0.0, totalSec);
      return TimerComputedView(
        elapsedSeconds: elapsed,
        displayClock: StudyDateUtils.formatCountdownClock(remaining),
        fraction: totalSec > 0 ? (elapsed / totalSec).clamp(0.0, 1.0) : 0.0,
        lap: 1,
        isBreak: false,
        stars: 0,
        effectiveFocusMin: effectiveFocusMin,
        effectiveBreakMin: effectiveBreakMin,
      );
    } else {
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
  }
}
