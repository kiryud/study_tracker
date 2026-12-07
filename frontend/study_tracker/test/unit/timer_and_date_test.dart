import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/timer/service/timer_service.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/models/seed_data.dart';
import '../helpers/test_data.dart';

void main() {
  group('StudyDateUtils (ver.1.0.1)', () {
    test('2026-12-01 기준 인덱스 701 및 요일 계산 검증', () {
      final idx = StudyDateUtils.dayIndexFromIso('2026-12-01');
      expect(idx, StudyDateUtils.referenceToday);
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
      expect(midnightDay, StudyDateUtils.referenceToday);
      expect(shiftedDay, StudyDateUtils.referenceToday - 1);
    });
  });

  group('TimerService (ver.1.0.1 노드 상속 및 포모도로 규칙)', () {
    const svc = TimerService();

    test('노드 -> 부모 영역 -> 설정 기본값 순서로 집중·휴식 시간을 상속한다', () {
      final lanes = TestData.sampleLanes();
      final areaTimers = {
        '수능': const AreaRootTimer(
          areaName: '수능',
          isOverridden: true,
          focusMin: 50,
          breakMin: 10,
        ),
      };

      // 1) 미수정 자손 노드는 부모(수능) 값을 상속
      final (f1, b1, _) = svc.resolveFocusBreak(
        nodeId: 'math',
        tree: NodeTree(SeedData.defaultNodes()),
        lanes: lanes,
        areaTimers: areaTimers,
        defaultFocusMin: 25,
        defaultBreakMin: 5,
      );
      expect(f1, 50);
      expect(b1, 10);

      // 2) 직접 고친 자손 노드는 자신의 값을 우선 사용
      final overriddenLanes = lanes
          .map(
            (l) => l.id == 'math'
                ? l.copyWith(
                    isTimerOverridden: true,
                    customFocusMin: 40,
                    customBreakMin: 8,
                  )
                : l,
          )
          .toList();
      final (f2, b2, _) = svc.resolveFocusBreak(
        nodeId: 'math',
        tree: NodeTree(SeedData.defaultNodes()),
        lanes: overriddenLanes,
        areaTimers: areaTimers,
        defaultFocusMin: 25,
        defaultBreakMin: 5,
      );
      expect(f2, 40);
      expect(b2, 8);

      // 3) 영역 오버라이드도 없으면 전체 설정 기본값 사용
      final (f3, b3, _) = svc.resolveFocusBreak(
        nodeId: 'gym',
        tree: NodeTree(SeedData.defaultNodes()),
        lanes: lanes,
        areaTimers: areaTimers,
        defaultFocusMin: 25,
        defaultBreakMin: 5,
      );
      expect(f3, 25);
      expect(b3, 5);
    });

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
