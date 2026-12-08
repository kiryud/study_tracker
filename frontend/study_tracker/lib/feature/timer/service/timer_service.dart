import '../../../core/enum/app_enums.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../models/domain_models.dart';
import '../../../models/node_tree.dart';
import '../models/timer_state.dart';

class TimerService {
  const TimerService();

  /// 노드별 집중·휴식 시간: [nodeId]에서 루트 쪽으로 올라가며 처음 만나는
  /// 직접 고친 값(TreeNode.timer). 없으면 설정 기본값. 세 번째 값은 어디서
  /// 왔는지(화면 표시).
  (int focusMin, int breakMin, String inheritedFrom) resolveFocusBreak({
    required String? nodeId,
    required NodeTree tree,
    required int defaultFocusMin,
    required int defaultBreakMin,
  }) {
    for (final n in tree.ancestors(nodeId).reversed) {
      final t = n.timer;
      if (t == null) continue;
      final self = n.id == nodeId;
      final from = switch ((self, n.isRoot)) {
        (true, true) => '${n.name} 영역 직접 설정',
        (true, false) => '이 대상 직접 설정',
        (false, true) => '${n.name} 영역 값 상속',
        (false, false) => '${n.name} 값 상속',
      };
      return (t.focusMin, t.breakMin, from);
    }
    return (defaultFocusMin, defaultBreakMin, '전체 설정 기본값');
  }

  /// 화면에 그릴 값.
  /// - 스톱워치: 지난 시간을 숫자로.
  /// - 포모도로 칸: 원판과 카운트다운은 같은 시간 규격([withBreak])이다.
  ///   원판은 [TimerComputedView.fraction]·바퀴·별로, 카운트다운은 지금 단계
  ///   (휴식 켬: 집중 또는 휴식, 휴식 끔: 한 바퀴)의 남은 시간을 숫자로 그린다.
  ///   휴식 끔: 쉬지 않고 한 바퀴를 집중+휴식 길이로 돌고 바퀴마다 별 하나.
  TimerComputedView computeView({
    required TimerKind kind,
    required bool withBreak,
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
    if (!withBreak) {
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
