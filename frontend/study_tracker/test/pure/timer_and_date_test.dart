import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/timer/service/timer_service.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import '../helpers/test_data.dart';

void main() {
  group('StudyDateUtils (ver.1.0.1)', () {
    test('2026-12-01 기준 인덱스 701 및 요일 계산 검증', () {
      final idx = StudyDateUtils.dayIndexFromIso('2026-12-01');
      expect(idx, 701);
      expect(StudyDateUtils.weekdayOf(idx), '화');
      expect(StudyDateUtils.formatMonthDayWeek(idx), '12월 1일(화)');
      expect(StudyDateUtils.isoFromDayIndex(idx), '2026-12-01');
    });

    test('하루 시작 시각(04:00) 경계에 따른 날짜 분리 검증', () {
      // 2026-12-01 02:30 KST -> 04:00 시작 기준 전날(11/30)로 산정
      final earlyDec1Ms = DateTime.utc(
        2026,
        12,
        1,
        2,
        30,
      ).subtract(const Duration(hours: 9)).millisecondsSinceEpoch;
      final midnightDay = StudyDateUtils.dayIndexFromEpochMs(
        earlyDec1Ms,
        dayStart: '00:00',
      );
      final shiftedDay = StudyDateUtils.dayIndexFromEpochMs(
        earlyDec1Ms,
        dayStart: '04:00',
      );
      expect(midnightDay, 701);
      expect(shiftedDay, 701 - 1);
    });
  });

  group('TimerService (ver.1.0.1 노드 상속 및 포모도로 규칙)', () {
    const svc = TimerService();

    /// 예시 트리에서 [timers]의 노드에 직접 정한 시간을 넣은 트리
    NodeTree treeWith(Map<String, NodeTimer> timers) => NodeTree([
      for (final n in TestData.seedNodes())
        timers[n.id] == null ? n : n.copyWith(timer: timers[n.id]),
    ]);

    (int, int) resolve(NodeTree t, String id) {
      final (f, b, _) = svc.resolveFocusBreak(
        nodeId: id,
        tree: t,
        defaultFocusMin: 25,
        defaultBreakMin: 5,
      );
      return (f, b);
    }

    test(
      '노드 -> 가장 가까운 부모(중간 노드 포함) -> 설정 기본값 순서로 상속한다',
      skip: needsSeedFile,
      () {
        final rootId = NodeTree(TestData.seedNodes()).rootNamed('수능')!.id;
        final area = treeWith({
          rootId: const NodeTimer(focusMin: 50, breakMin: 10),
        });
        // 1) 직접 고치지 않은 자손은 영역 값
        expect(resolve(area, 'math'), (50, 10));
        // 2) 중간 노드(수학)에 정하면 그 아래는 중간 노드 값
        final mid = treeWith({
          rootId: const NodeTimer(focusMin: 50, breakMin: 10),
          'n_math': const NodeTimer(focusMin: 45, breakMin: 9),
        });
        expect(resolve(mid, 'math'), (45, 9));
        expect(resolve(mid, 'kor'), (50, 10));
        // 3) 직접 고친 노드는 자기 값
        final own = treeWith({
          'n_math': const NodeTimer(focusMin: 45, breakMin: 9),
          'math': const NodeTimer(focusMin: 40, breakMin: 8),
        });
        expect(resolve(own, 'math'), (40, 8));
        // 4) 어디에도 없으면 설정 기본값
        expect(resolve(mid, 'gym'), (25, 5));
      },
    );

    test('무중단 모드의 한 바퀴는 집중+휴식의 합(30분)이며 십자별은 최대 24개까지 증가한다', () {
      const startMs = 1000000;
      // 35분 경과 -> 30분 1바퀴 완료 후 2바퀴째 진행 (별 1개, lap = 2)
      final view1 = svc.computeView(
        kind: .pomo,
        pomoMode: .nonStop,
        run: const ActiveTimerRun(startMs: startMs),
        nowMs: startMs + 35 * 60 * 1000,
        effectiveFocusMin: 25,
        effectiveBreakMin: 5,
      );
      expect(view1.nonStopOneLapMinutes, 30);
      expect(view1.lap, 2);
      expect(view1.stars, 1);

      // 30바퀴 경과 시에도 별은 24개로 제한되고 타이머는 계속 돈다
      final viewMax = svc.computeView(
        kind: .pomo,
        pomoMode: .nonStop,
        run: const ActiveTimerRun(startMs: startMs),
        nowMs: startMs + 30 * 30 * 60 * 1000,
        effectiveFocusMin: 25,
        effectiveBreakMin: 5,
      );
      expect(viewMax.lap, 31);
      expect(viewMax.stars, 24);
    });
  });
}
