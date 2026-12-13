import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/timer/service/timer_service.dart';
import 'package:study_tracker/models/domain_models.dart';

void main() {
  group('포모도로 칸 계산: 원판과 카운트다운은 같은 규격', () {
    const svc = TimerService();
    const start = 1000000;
    TimerComputedViewLike v(bool withBreak, double min, TimerKind kind) {
      final r = svc.computeView(
        kind: kind,
        withBreak: withBreak,
        run: const ActiveTimerRun(startMs: start),
        nowMs: start + (min * 60 * 1000).round(),
        effectiveFocusMin: 25,
        effectiveBreakMin: 5,
      );
      return (
        clock: r.displayClock,
        frac: r.fraction,
        brk: r.isBreak,
        lap: r.lap,
      );
    }

    test('휴식 켬: 집중 중에는 집중 남은 시간', () {
      final r = v(true, 10, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(15 * 60));
      expect(r.brk, isFalse);
      expect(r.frac, closeTo(10 / 25, 1e-9));
    });

    test('휴식 켬: 휴식 중에는 휴식 남은 시간', () {
      final r = v(true, 27, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(3 * 60));
      expect(r.brk, isTrue);
    });

    test('휴식 켬: 다음 사이클 집중으로 돌아옴', () {
      final r = v(true, 31, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(24 * 60));
      expect(r.brk, isFalse);
    });

    test('휴식 끔: 지금 바퀴(집중+휴식 30분)의 남은 시간', () {
      final r = v(false, 35, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(25 * 60));
      expect(r.lap, 2);
    });

    test('시작 전에는 집중 길이(휴식 켬) / 바퀴 길이(휴식 끔)', () {
      expect(v(true, 0, .pomo).clock, '25:00');
      expect(v(false, 0, .pomo).clock, '30:00');
    });

    test('스톱워치는 지난 시간', () {
      expect(
        v(true, 61, .stopwatch).clock,
        StudyDateUtils.formatClockSeconds(61 * 60),
      );
    });
  });
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
