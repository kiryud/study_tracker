// 데이터 하드코딩 삭제: 목표 그래프·노드 연결·영역 색은 상태(저장)에서,
// 통계 숫자는 기록에서 계산한다.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/goal_graph.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/ui/widget/common/node_color.dart';

/// 하루 [day]의 KST 10시(하루 시작 04:00 이후)
int _ms(int day, [int minutes = 0]) => StudyDateUtils.dateFromDayIndex(
  day,
).add(Duration(hours: 1, minutes: minutes)).millisecondsSinceEpoch;

GoalNode _g(String id, {int layer = 1, bool completed = false}) => GoalNode(
  id: id,
  layer: layer,
  path: '영역A › 가운데',
  title: id,
  x: 0,
  y: 0,
  done: 0,
  total: 0,
  unit: '',
  completed: completed,
);

AppState _base() => AppState.initial().copyWith(
  nodes: const [],
  lanes: const [],
  bars: const [],
  checks: const [],
  plannerRecords: const [],
  trackerLogs: const [],
  routines: const [],
  goalNodes: const {},
  goalGates: const {},
  goalEdges: const [],
  nodeLinks: const [],
);

void main() {
  group('저장: 목표 그래프·노드 연결·영역 색', () {
    test('관문·간선·연결·루트 색이 저장 후 다시 불러와도 같음', () {
      final st = _base().copyWith(
        nodes: const [
          TreeNode(
            createdAtMs: 0,
            id: 'A:영역A',
            parentId: null,
            name: '영역A',
            colorHex: '#123456',
          ),
        ],
        goalGates: const {
          'g1': SequenceGate(
            id: 'g1',
            layer: 1,
            label: '관문',
            sources: ['a', 'b'],
            requiredCount: 1,
            x: 10,
            y: 20,
          ),
        },
        goalEdges: const [
          GoalEdge(layer: 1, from: 'a', to: 'g1'),
          GoalEdge(layer: 2, from: 'x', to: 'y', kind: 'rel'),
        ],
        nodeLinks: const [NodeLink(a: 'a', b: 'b', kind: 'same')],
      );
      final raw = jsonDecode(jsonEncode(st.toPersistJson()));
      final back = _base().mergePersisted(raw as Map<String, dynamic>);
      expect(back.goalGates['g1']!.sources, ['a', 'b']);
      expect(back.goalGates['g1']!.requiredCount, 1);
      expect(back.goalGates['g1']!.x, 10);
      expect(back.goalEdges.map((e) => '${e.layer}${e.from}${e.to}${e.kind}'), [
        '1ag1seq',
        '2xyrel',
      ]);
      expect(back.nodeLinks.single.kind, 'same');
      expect(back.tree.rootNamed('영역A')!.colorHex, '#123456');
    });

    test('v4 → v5: 관문·간선·연결이 없으면 빈 값, 있으면 그대로', () {
      final empty = migrateAppStateJson({'schemaVersion': 4});
      expect(empty['schemaVersion'], AppState.schemaVersion);
      expect(empty['goalGates'], isEmpty);
      expect(empty['goalEdges'], isEmpty);
      expect(empty['nodeLinks'], isEmpty);
      final kept = migrateAppStateJson({
        'schemaVersion': 4,
        'goalEdges': [
          {'layer': 1, 'from': 'a', 'to': 'b'},
        ],
      });
      expect(kept['goalEdges'], hasLength(1));
    });

    test('영역 색: 루트 노드의 색, 없으면 기본 색', () {
      final st = _base().copyWith(
        nodes: const [
          TreeNode(
            createdAtMs: 0,
            id: 'A:가',
            parentId: null,
            name: '가',
            colorHex: '#AA0000',
          ),
          TreeNode(createdAtMs: 0, id: 'A:나', parentId: null, name: '나'),
        ],
      );
      expect(areaColorOf(st, '가'), AppColors.parseHex('#AA0000'));
      expect(areaColorOf(st, '나'), AppColors.areaFallback);
      expect(areaColorOf(st, '없음'), AppColors.areaFallback);
    });
  });

  group('목표 그래프 잠금은 상태의 간선을 따른다', () {
    test('선행 노드를 끝내야 열림, 간선을 지우면 잠금도 없어짐', () {
      final st = _base().copyWith(
        goalNodes: {'a': _g('a'), 'b': _g('b')},
        goalEdges: const [GoalEdge(layer: 1, from: 'a', to: 'b')],
      );
      expect(isGoalNodeLocked(st, 'b', 1), isTrue);
      expect(isGoalNodeLocked(st, 'a', 1), isFalse);
      final done = st.copyWith(
        goalNodes: {'a': _g('a', completed: true), 'b': _g('b')},
      );
      expect(isGoalNodeLocked(done, 'b', 1), isFalse);
      expect(
        isGoalNodeLocked(st.copyWith(goalEdges: const []), 'b', 1),
        isFalse,
      );
    });

    test('관문: 필요한 개수를 채워야 열림. 연관 간선과 다른 층은 잠금에 안 씀', () {
      const gate = SequenceGate(
        id: 'g',
        layer: 1,
        label: '',
        sources: ['a', 'b', 'c'],
        requiredCount: 2,
        x: 0,
        y: 0,
      );
      final st = _base().copyWith(
        goalNodes: {
          'a': _g('a', completed: true),
          'b': _g('b'),
          'c': _g('c'),
          'd': _g('d'),
        },
        goalGates: const {'g': gate},
        goalEdges: const [
          GoalEdge(layer: 1, from: 'g', to: 'd'),
          GoalEdge(layer: 1, from: 'b', to: 'c', kind: 'rel'),
          GoalEdge(layer: 2, from: 'b', to: 'a'),
        ],
      );
      expect(gateFulfilledCount(st, gate), 1);
      expect(isGoalNodeLocked(st, 'd', 1), isTrue);
      expect(isGoalNodeLocked(st, 'c', 1), isFalse);
      expect(isGoalNodeLocked(st, 'a', 1), isFalse);
      final two = st.copyWith(
        goalNodes: {...st.goalNodes, 'c': _g('c', completed: true)},
      );
      expect(gateFulfilledCount(two, gate), 2);
      expect(isGoalNodeLocked(two, 'd', 1), isFalse);
    });
  });

  group('통계는 기록에서 계산', () {
    final today = _base().todayIndex;
    final mon = _base().weekStartOf(today);

    test('데이터가 없으면 0', () {
      final st = _base();
      expect(totalMinutes(st, today - 30, today), 0);
      expect(planCheckCounts(st, today - 30, today), (planned: 0, done: 0));
      expect(routineHistoryCounts(st.routines, today), (done: 0, total: 0));
      expect(percentOf(0, 0), 0);
    });

    test('기간 시간: 플래너 기록 + 측정(등록 여부 상관없이 한 번, 시험 제외)', () {
      final st = _base().copyWith(
        plannerRecords: [
          PlannerRecord.timed(
            id: 'r',
            startMs: StudyDateUtils.epochMsAt(today, 720),
            endMs: StudyDateUtils.epochMsAt(today, 780),
            laneId: 'x',
            title: '',
          ),
        ],
        trackerLogs: [
          TrackerLogEntry(
            id: 'l1',
            startMs: _ms(today),
            endMs: _ms(today, 30),
            nodeId: 'x',
          ),
          TrackerLogEntry(
            id: 'l2',
            startMs: _ms(today, 40),
            endMs: _ms(today, 70),
            nodeId: 'x',
            registered: true,
          ),
          TrackerLogEntry(
            id: 'l3',
            startMs: _ms(today),
            endMs: _ms(today, 30),
            nodeId: 'x',
            isExam: true,
          ),
          TrackerLogEntry(
            id: 'l4',
            startMs: _ms(today - 40),
            endMs: _ms(today - 40, 30),
            nodeId: 'x',
          ),
        ],
      );
      // 플래너 60 + 등록 안 한 측정 30 + 등록한 측정 30(등록해도 복제하지 않음).
      // 겹치지 않는 시각이라 그대로 더해진다(겹치면 한 번, issues_1208 AA).
      expect(totalMinutes(st, today - 6, today), 120);
    });

    test('계획 대비: 기간 안 확인 항목 중 했음', () {
      PlanCheckItem ck(String id, int day, PlanCheckStatus s) => PlanCheckItem(
        id: id,
        day: day,
        laneId: 'x',
        title: '',
        kindLabel: '',
        status: s,
      );
      final st = _base().copyWith(
        checks: [
          ck('1', today, .done),
          ck('2', today, .notDone),
          ck('3', today - 1, .done),
          ck('4', today - 20, .done),
        ],
      );
      final c = planCheckCounts(st, today - 6, today);
      expect(c, (planned: 3, done: 2));
      expect(percentOf(c.done, c.planned), 67);
    });

    test('루틴 달성: 오늘 앞 6일 중 해당 없는 날(평일 루틴의 주말·만들기 전)은 빼고 셈', () {
      // 701(화) 기준 지난 6일: 695(수)…700(월). 698·699는 주말.
      const d = 701;
      final rs = [
        const RoutineEntry(
          id: 'a',
          title: '',
          weekdays: RoutineEntry.weekdayDays,
          doneDays: {695, 697, 700, d},
        ),
        const RoutineEntry(id: 'b', title: '', startDay: 699, doneDays: {699}),
      ];
      expect(rs[0].historyBefore(d), [1, 0, 1, null, null, 1]);
      expect(rs[1].historyBefore(d), [null, null, null, null, 1, 0]);
      expect(routineHistoryCounts(rs, d), (done: 4, total: 6));
    });

    test('새 루틴(오늘 만듦)의 지난 6일은 모두 해당 없음, 했음은 그날만', () {
      final r = const RoutineEntry(
        id: 'a',
        title: '',
        startDay: 701,
      ).withDone(701, true);
      expect(r.historyBefore(701).every((h) => h == null), isTrue);
      expect(r.doneOn(701), isTrue);
      expect(r.doneOn(702), isFalse);
      expect(r.historyBefore(702).last, 1);
    });

    test('수량: 다른 날 센 수량은 오늘 0, 목표에 닿으면 그날 했음', () {
      final r = const RoutineEntry(
        id: 'a',
        title: '',
        qtyGoal: 30,
      ).withQty(701, 30);
      expect(r.doneOn(701), isTrue);
      expect(r.qtyOn(702), 0);
      expect(r.withQty(701, 10).doneOn(701), isFalse);
    });

    test('노드를 잰 세션 수: 구간이 여럿이어도 세션 하나는 한 번, 기간 밖은 뺌', () {
      PlanBar bar(String id, String lane, {String unit = '회'}) => PlanBar(
        id: id,
        laneId: lane,
        title: id,
        kind: '시간식',
        startDay: today - 10,
        endDay: today + 10,
        unit: unit,
      );
      final st = _base().copyWith(
        bars: [
          bar('p0', 'q', unit: '쪽'),
          bar('p1', 'a'),
          bar('p2', 'b'),
        ],
        trackerLogs: [
          // a는 오늘 쟀음 → 건너뜀
          TrackerLogEntry(
            id: 'a1',
            startMs: _ms(today),
            endMs: _ms(today, 5),
            nodeId: 'a',
          ),
          // b는 이번 주 두 세션(한 세션은 구간 두 개), 지난주 하나
          TrackerLogEntry(
            id: 'b1',
            sessionId: 's1',
            startMs: _ms(mon),
            endMs: _ms(mon, 5),
            nodeId: 'b',
          ),
          TrackerLogEntry(
            id: 'b2',
            sessionId: 's1',
            startMs: _ms(mon, 6),
            endMs: _ms(mon, 9),
            nodeId: 'b',
          ),
          TrackerLogEntry(
            id: 'b3',
            sessionId: 's2',
            startMs: _ms(mon, 60),
            endMs: _ms(mon, 70),
            nodeId: 'b',
          ),
          TrackerLogEntry(
            id: 'b4',
            startMs: _ms(mon - 3),
            endMs: _ms(mon - 3, 5),
            nodeId: 'b',
          ),
        ],
      );
      expect(sessionCountOf(st, 'b', mon, today), 2);
      expect(sessionCountOf(st, 'a', today, today), 1);
      expect(sessionCountOf(st, 'q', mon, today), 0);
    });
  });
}
