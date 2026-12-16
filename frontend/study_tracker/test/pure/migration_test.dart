// 저장 형식 v1 → v2 (1층 노드 트리) 마이그레이션 (rework_plan 3장 1번)
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/local/service/sqlite_service.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import '../helpers/test_data.dart';

/// 예전(v1) 앱이 저장하던 모양: 줄에 area·path, nodes·schemaVersion 없음
Map<String, dynamic> _v1() => {
  'themeSetting': 'dark',
  'someFutureField': {'keep': true},
  'lanes': [
    {
      'id': 'math',
      'area': '수능',
      'path': '수능 › 수학 › 개념 학습',
      'shortLabel': '수학 개념',
      'parts': ['수능', '수학', '개념 학습'],
      'colorHex': '#2F63D8',
    },
    {
      'id': 'mathp',
      'area': '수능',
      'path': '수능 › 수학 › 기출 풀이',
      'shortLabel': '수학 기출',
      'parts': ['수능', '수학', '기출 풀이'],
      'colorHex': '#5A86EA',
    },
    {
      'id': 'lin',
      'area': '대학',
      'path': '대학 › 전공 › 선형대수',
      'shortLabel': '선형대수',
      'parts': ['대학', '전공', '선형대수'],
      'colorHex': '#7A4FD0',
      'isHidden': true,
    },
    {
      'id': 'gym',
      'area': '운동',
      'path': '운동 › 근력',
      'shortLabel': '근력',
      'parts': ['운동', '근력'],
      'colorHex': '#D6790F',
    },
  ],
  'bars': [
    {
      'id': 'b1',
      'laneId': 'lin',
      'title': '선형대수 예습',
      'kind': '해야 하는 것',
      'startDay': 10,
      'endDay': 20,
      'done': 0,
      'total': 4,
      'unit': '장',
    },
  ],
};

void main() {
  group('v1 → v2', () {
    final out = migrateAppStateJson(_v1());
    final tree = NodeTree([
      for (final e in out['nodes'] as List)
        TreeNode.fromJson(e as Map<String, dynamic>),
    ]);

    test('최신 버전, 줄에서 area·path·parts를 지움(parts는 v23에서 트리로)', () {
      expect(out['schemaVersion'], AppState.schemaVersion);
      for (final l in out['lanes'] as List) {
        expect((l as Map).containsKey('area'), isFalse);
        expect(l.containsKey('path'), isFalse);
        expect(l.containsKey('parts'), isFalse);
        expect(l['shortLabel'], isNotEmpty);
      }
    });

    test('줄 path로 트리를 만듦: 영역 루트, 중간 노드 하나로 합침, 줄 id 그대로', () {
      expect(tree.roots.map((n) => n.id), ['A:수능', 'A:대학', 'A:운동']);
      expect(tree.pathOf('math'), '수능 › 수학 › 개념 학습');
      expect(tree.pathOf('mathp'), '수능 › 수학 › 기출 풀이');
      expect(
        tree.nodeOf('math')!.parentId,
        tree.nodeOf('mathp')!.parentId,
        reason: '같은 부모·같은 이름(수학)은 노드 하나',
      );
      expect(tree.pathOf('gym'), '운동 › 근력');
      expect(tree.nodeOf('gym')!.parentId, 'A:운동');
    });

    test('줄 순서가 노드 순서, 숨긴 줄은 숨긴 노드, 기간은 없음', () {
      final mid = tree.nodeOf('math')!.parentId;
      expect(tree.allKidsOf(mid).map((n) => n.id), ['math', 'mathp']);
      expect(tree.nodeOf('lin')!.hidden, isTrue);
      expect(tree.nodes.every((n) => n.ownPeriod == null), isTrue);
    });

    test('모르는 필드와 다른 데이터는 그대로', () {
      expect(out['themeSetting'], 'dark');
      expect(out['someFutureField'], {'keep': true});
      expect((out['bars'] as List).single['laneId'], 'lin');
    });

    test('계획이 가리키는 줄은 모두 트리 노드로 존재', () {
      for (final b in out['bars'] as List) {
        expect(tree.contains((b as Map)['laneId'] as String), isTrue);
      }
    });

    test('다시 돌려도 같음', () {
      final again = migrateAppStateJson(
        jsonDecode(jsonEncode(out)) as Map<String, dynamic>,
      );
      expect(jsonEncode(again), jsonEncode(out));
    });

    test('입력 JSON은 건드리지 않음', () {
      final input = _v1();
      migrateAppStateJson(input);
      expect((input['lanes'] as List).first['area'], '수능');
      expect(input.containsKey('nodes'), isFalse);
    });
  });

  test('불러오면 줄의 영역·경로를 트리에서 계산', () {
    final st = AppState.initial().mergePersisted(_v1());
    final lin = st.laneById('lin')!;
    expect(lin.area, '대학');
    expect(lin.path, '대학 › 전공 › 선형대수');
    expect(st.lanes.map((l) => l.id), ['math', 'mathp', 'lin', 'gym']);
    expect(st.lanes.every((l) => identical(l.tree, st.tree)), isTrue);
  });

  test('저장하면 v2: nodes가 있고 줄에는 area·path가 없음', skip: needsSeedFile, () {
    final j = TestData.seedState().toPersistJson();
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j['nodes'], isNotEmpty);
    expect((j['lanes'] as List).first.containsKey('area'), isFalse);
    // 저장한 것을 다시 불러와도 같은 트리
    final back = AppState.initial().mergePersisted(
      jsonDecode(jsonEncode(j)) as Map<String, dynamic>,
    );
    expect(back.nodes, TestData.seedState().nodes);
  });

  test('SQLite onUpgrade: 저장된 앱 상태를 읽어 옮겨 다시 씀', () async {
    String? stored = jsonEncode(_v1());
    var writes = 0;
    await SqliteService.migrateStoredAppState(
      read: () async => stored,
      write: (p) async {
        stored = p;
        writes++;
      },
    );
    expect(writes, 1);
    final j = jsonDecode(stored!) as Map<String, dynamic>;
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j['nodes'], isNotEmpty);
  });

  test('SQLite onUpgrade: 저장된 것이 없으면 아무것도 안 씀', () async {
    var writes = 0;
    await SqliteService.migrateStoredAppState(
      read: () async => null,
      write: (_) async => writes++,
    );
    expect(writes, 0);
  });

  group('v2 → v3: 트래커 칸 포모도로 | 스톱워치 | 시험 | 기록', () {
    Map<String, dynamic> v2(String method, {bool withRun = false}) => {
      'schemaVersion': 2,
      'timerMethod': method,
      'countdownMinutes': 40,
      if (withRun) 'activeRun': {'startMs': 1000, 'pauseAccMs': 0},
    };

    test('카운트다운은 포모도로 칸의 카운트다운 보기, countdownMinutes는 버림', () {
      final j = migrateAppStateJson(v2('down'));
      expect(j['schemaVersion'], AppState.schemaVersion);
      expect(j['pomoView'], 'countdown');
      expect(j.containsKey('timerMethod'), isFalse);
      expect(j.containsKey('countdownMinutes'), isFalse);
    });

    test('포모도로·카운트업은 원판 보기', () {
      expect(migrateAppStateJson(v2('pomo'))['pomoView'], 'dial');
      expect(migrateAppStateJson(v2('up'))['pomoView'], 'dial');
    });

    test('저장된 측정에 종류: 카운트업이면 스톱워치, 아니면 포모도로', () {
      final up = migrateAppStateJson(v2('up', withRun: true));
      expect(
        ActiveTimerRun.fromJson(up['activeRun'] as Map<String, dynamic>).kind,
        TimerKind.stopwatch,
      );
      final down = migrateAppStateJson(v2('down', withRun: true));
      expect(
        ActiveTimerRun.fromJson(down['activeRun'] as Map<String, dynamic>).kind,
        TimerKind.pomo,
      );
    });

    test('불러오면 보기가 들어오고 다시 돌려도 같음', () {
      expect(
        AppState.initial().mergePersisted(v2('down')).pomoView,
        PomoView.countdown,
      );
      final once = migrateAppStateJson(v2('up', withRun: true));
      final twice = migrateAppStateJson(
        jsonDecode(jsonEncode(once)) as Map<String, dynamic>,
      );
      expect(jsonEncode(twice), jsonEncode(once));
    });

    test('측정·구간 JSON 왕복', () {
      const run = ActiveTimerRun(
        startMs: 5,
        kind: TimerKind.stopwatch,
        laps: [LapRecord(name: '개념', elapsedSeconds: 12.5)],
      );
      final back = ActiveTimerRun.fromJson(
        jsonDecode(jsonEncode(run.toJson())) as Map<String, dynamic>,
      );
      expect(back.kind, TimerKind.stopwatch);
      expect(back.laps, run.laps);
    });
  });

  test(
    '예시 데이터: 계획·기록·측정이 가리키는 줄은 모두 있음(bio→bio27, lin 없음)',
    skip: needsSeedFile,
    () {
      final st = TestData.seedState();
      final ids = {for (final l in st.lanes) l.id};
      final refs = {
        ...st.bars.map((b) => b.laneId),
        ...st.plannerRecords.map((r) => r.laneId),
        ...st.trackerLogs.map((r) => r.nodeId).whereType<String>(),
        ...st.schedules.map((s) => s.laneId).whereType<String>(),
      };
      expect(refs.difference(ids), isEmpty);
      expect(ids, contains('bio27'));
      expect(ids, isNot(contains('lin')));
      expect(ids, isNot(contains('bio')));
      expect(TestData.seedLanesRaw().length, 24);
    },
  );

  group('v5 → v6: 오늘 측정 패널 접힘 상태 삭제', () {
    test('trackerPanelCollapsed 키를 버리고 버전을 올림, 두 번 불러도 같음', () {
      final j = migrateAppStateJson({
        'schemaVersion': 5,
        'trackerPanelCollapsed': true,
        'railCollapsed': true,
      });
      expect(j.containsKey('trackerPanelCollapsed'), isFalse);
      expect(j['railCollapsed'], isTrue);
      expect(j['schemaVersion'], AppState.schemaVersion);
      expect(migrateAppStateJson(Map.of(j)), j);
    });

    test('저장 JSON에 trackerPanelCollapsed가 없음', skip: needsSeedFile, () {
      final j = TestData.seedState().toPersistJson();
      expect(j.containsKey('trackerPanelCollapsed'), isFalse);
    });
  });

  test('v6 → v7: 버전만 올림(예전 저장본에는 진행 중 시험이 없음), 두 번 불러도 같음', () {
    final j = migrateAppStateJson({'schemaVersion': 6, 'railCollapsed': true});
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j.containsKey('activeExamRun'), isFalse);
    expect(j['railCollapsed'], isTrue);
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v7 → v8: 버전만 올림(진행 중 시험의 끝난 과목 시작 시각은 비워 둠), 두 번 불러도 같음', () {
    final run = {
      'templateId': 'x',
      'stepIndex': 1,
      'stepStartMs': 2000,
      'overallStartMs': 1000,
      'outcomes': [
        {'subjectName': '국어', 'plannedMinutes': 80, 'usedSeconds': 60.0},
      ],
    };
    final j = migrateAppStateJson({
      'schemaVersion': 7,
      'examTemplates': [
        {'id': 'x', 'name': '', 'kind': 'single', 'area': '', 'items': []},
      ],
      'activeExamRun': run,
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final st = AppState.initial().mergePersisted(j);
    expect(st.activeExamRun!.outcomes.single.startMs, isNull);
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v8 → v9: 버전만 올림(예전 저장본에는 결과 창이 없음), 두 번 불러도 같음', () {
    final j = migrateAppStateJson({'schemaVersion': 8});
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(AppState.initial().mergePersisted(j).pendingStopResult, isNull);
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v9 → v10: 영역 우선순위·영역 타이머를 이름 대신 루트 id로, 없는 이름은 버림', () {
    final j = migrateAppStateJson({
      'schemaVersion': 9,
      'nodes': [
        {'id': 'r1', 'parentId': null, 'name': '수능'},
        {'id': 'r2', 'parentId': null, 'name': '운동'},
        {'id': 'k', 'parentId': 'r1', 'name': '수학'},
      ],
      'periodPriorities': [
        {
          'id': 'p',
          'name': '기간',
          'startDay': 0,
          'endDay': 9,
          'areaOrder': ['운동', '없는 영역', '수능'],
          'innerLaneOrder': {
            '수능': ['k'],
            '없는 영역': ['x'],
          },
        },
      ],
      'areaTimers': {
        '수능': {
          'areaName': '수능',
          'isOverridden': true,
          'focusMin': 50,
          'breakMin': 10,
        },
        '없는 영역': {'areaName': '없는 영역', 'isOverridden': true},
      },
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final rule = (j['periodPriorities'] as List).single as Map;
    expect(rule['areaOrder'], ['r2', 'r1']);
    expect(rule['innerLaneOrder'], {
      'r1': ['k'],
    });
    // v15에서 영역 타이머는 루트 노드로 옮겨짐
    expect(j.containsKey('areaTimers'), isFalse);
    final st = AppState.initial().mergePersisted(j);
    expect(
      st.tree.nodeOf('r1')!.timer,
      const NodeTimer(focusMin: 50, breakMin: 10),
    );
    expect(st.tree.nodeOf('r2')!.timer, isNull);
    expect([for (final r in st.areaRootsAt(0)) r.id], ['r2', 'r1']);
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v10 → v11: 측정 시계·앱이 죽은 기록 고치기는 없으면 빈 값', () {
    final j = migrateAppStateJson({
      'schemaVersion': 10,
      'activeRun': {'startMs': 1000},
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final st = AppState.initial().mergePersisted(j);
    expect(st.measureClock, isNull);
    expect(st.crashFixLogId, isNull);
    expect(st.activeRun!.startMs, 1000);
  });

  test('v11 → v12: 주 시작 요일 글자 → 번호, 하루 시작 시각은 고를 수 있는 값으로', () {
    Map<String, dynamic> m(Object w, String d) => migrateAppStateJson({
      'schemaVersion': 11,
      'weekStartDay': w,
      'dayStartTime': d,
    });
    expect(m('월', '04:00')['weekStartDay'], 0);
    expect(m('일요일', '04:00')['weekStartDay'], 6);
    expect(m('아무거나', '04:00')['weekStartDay'], 0);
    expect(m('화', '02:00')['dayStartTime'], '03:00');
    expect(m('화', '04:00')['dayStartTime'], '04:00');
    expect(m('화', '23:00')['dayStartTime'], '06:00');
    final st = AppState.initial().mergePersisted(m('토', '1:30'));
    expect(st.weekStartDay, 5);
    expect(st.dayStartTime, '00:00'); // 1:30은 00:00이 가장 가까움
  });

  test('v12 → v13: 하루 시작 시각 이력은 비어 있음, 저장 후 다시 읽어도 같음', () {
    final j = migrateAppStateJson({
      'schemaVersion': 12,
      'dayStartTime': '05:00',
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final st = AppState.initial().mergePersisted(j);
    expect(st.pastDayStarts, isEmpty);
    final withPast = st.copyWith(
      pastDayStarts: const [DayStartSpan(untilMs: 100, value: '04:00')],
    );
    final back = AppState.initial().mergePersisted(withPast.toPersistJson());
    expect(back.dayStartAt(99), '04:00');
    expect(back.dayStartAt(100), '05:00');
  });

  test('v13 → v14: 진행 중 시험에 템플릿 복사본, 템플릿이 없으면 시험을 비움', () {
    Map<String, dynamic> run(String id) => {
      'templateId': id,
      'stepIndex': 0,
      'stepStartMs': 0,
      'overallStartMs': 0,
      'outcomes': const [],
    };
    const tpl = {
      'id': 'a',
      'name': '모의고사',
      'kind': 'single',
      'area': '',
      'items': [],
    };
    final kept = migrateAppStateJson({
      'schemaVersion': 13,
      'examTemplates': [tpl],
      'activeExamRun': run('a'),
    });
    expect((kept['activeExamRun'] as Map)['template'], tpl);
    final st = AppState.initial().mergePersisted(kept);
    expect(st.activeExamTemplate!.name, '모의고사');
    final gone = migrateAppStateJson({
      'schemaVersion': 13,
      'examTemplates': const [],
      'activeExamRun': run('a'),
    });
    expect(gone.containsKey('activeExamRun'), isFalse);
    expect(AppState.initial().mergePersisted(gone).isMeasuring, isFalse);
  });

  group('v3 → v4: 측정 중이던 것의 일시정지 시간은 구간에 넣지 않음', () {
    Map<String, dynamic> v3Run({required bool paused}) => {
      'schemaVersion': 3,
      'trackerTarget': {'nodeId': 'n'},
      'activeRun': {
        'startMs': 0,
        'pauseAccMs': 40000,
        'paused': paused,
        if (paused) 'pausedAtMs': 100000,
      },
    };

    test('일시정지 중: 닫힌 구간 길이 = 잰 시간(60초)', () {
      final st = AppState.initial().mergePersisted(
        migrateAppStateJson(v3Run(paused: true)),
      );
      final seg = st.activeRun!.segments.single;
      expect(seg.endMs - seg.startMs, 60000);
      expect(st.activeRun!.elapsedSecondsAt(100000), 60);
    });

    test('재던 중: 열린 구간이 잰 시간만큼(지금 − 일시정지 합)', () {
      final st = AppState.initial().mergePersisted(
        migrateAppStateJson(v3Run(paused: false)),
      );
      final run = st.activeRun!;
      final segs = run.segmentsClosedAt(100000, nodeId: 'n');
      expect(segs.single.endMs - segs.single.startMs, 60000);
      expect(run.elapsedSecondsAt(100000), 60);
    });
  });

  test('저장본의 재는 대상이 비어 있으면 합친 뒤에도 비어 있음', () {
    final withTarget = AppState.initial().copyWith(
      trackerTarget: const TrackerTarget(nodeId: 'n'),
    );
    final saved = AppState.initial().toPersistJson();
    expect(saved['trackerTarget'], isNull);
    expect(withTarget.mergePersisted(saved).trackerTarget, isNull);
  });

  test('v14 → v15: 줄·영역의 직접 고친 타이머를 노드로 옮기고 예전 키는 지움', () {
    final j = migrateAppStateJson({
      'schemaVersion': 14,
      'nodes': [
        {'id': 'r', 'parentId': null, 'name': '수능'},
        {'id': 'm', 'parentId': 'r', 'name': '수학'},
        {'id': 'k', 'parentId': 'r', 'name': '국어'},
      ],
      'lanes': [
        {
          'id': 'm',
          'shortLabel': '수학',
          'parts': ['수능', '수학'],
          'colorHex': '#000000',
          'isTimerOverridden': true,
          'customFocusMin': 40,
          'customBreakMin': 8,
        },
        {
          'id': 'k',
          'shortLabel': '국어',
          'parts': ['수능', '국어'],
          'colorHex': '#000000',
          'isTimerOverridden': false,
          'customFocusMin': 30,
          'customBreakMin': 6,
        },
      ],
      'areaTimers': {
        'r': {
          'rootId': 'r',
          'isOverridden': true,
          'focusMin': 50,
          'breakMin': 10,
        },
      },
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j.containsKey('areaTimers'), isFalse);
    expect((j['lanes'] as List).first, isNot(contains('customFocusMin')));
    final t = AppState.initial().mergePersisted(j).tree;
    expect(t.nodeOf('r')!.timer, const NodeTimer(focusMin: 50, breakMin: 10));
    expect(t.nodeOf('m')!.timer, const NodeTimer(focusMin: 40, breakMin: 8));
    expect(t.nodeOf('k')!.timer, isNull, reason: '직접 고치지 않은 값은 버림');
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v15 → v16: 루틴 done·history6Days를 지금을 오늘로 보고 날짜로 옮김', () {
    final j = migrateAppStateJson({
      'schemaVersion': 15,
      'dayStartTime': '04:00',
      'routines': [
        {
          'id': 'r',
          'title': '영단어',
          'done': true,
          'qtyGoal': 30,
          'qtyVal': 12,
          'history6Days': [1, 0, null, 1, 0, 1],
        },
      ],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final today = StudyDateUtils.dayIndexFromEpochMs(
      AppClock.nowMs(),
      dayStart: '04:00',
    );
    final r = AppState.initial().mergePersisted(j).routines.single;
    expect(r.doneDays, {today - 6, today - 3, today - 1, today});
    expect(r.qtyOn(today), 12);
    expect((j['routines'] as List).single, isNot(contains('history6Days')));
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v16 → v17: 투두 기한을 계획(todoId)으로, 계획 없는 기한은 첫 줄에 만듦', () {
    final j = migrateAppStateJson({
      'schemaVersion': 16,
      'lanes': [
        {
          'id': 'l1',
          'shortLabel': 'a',
          'parts': ['a'],
          'colorHex': '#000000',
        },
      ],
      'todos': [
        {'id': 'a', 'title': '있음', 'done': true, 'dueDay': 10},
        {'id': 'b', 'title': '계획 없음', 'done': false, 'dueDay': 12},
        {'id': 'c', 'title': '기한 없음', 'done': false, 'dueDay': null},
      ],
      'bars': [
        {
          'id': 'todo_bar_a',
          'laneId': 'l1',
          'title': '있음',
          'kind': '투두',
          'startDay': 10,
          'endDay': 10,
          'done': 1,
          'total': 1,
        },
      ],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final bars = (j['bars'] as List).cast<Map<String, dynamic>>();
    expect(
      [for (final b in bars) (b['todoId'], b['endDay'], b['done'])],
      [('a', 10, 0), ('b', 12, 0)],
    );
    expect((j['todos'] as List).first, isNot(contains('dueDay')));
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v17 → v18: 템플릿 기간 글자를 날짜·메모로', () {
    final j = migrateAppStateJson({
      'schemaVersion': 17,
      'templates': [
        {
          'id': 'a',
          'name': '방학',
          'periodLabel': '2026-12-20 ~ 2027-02-28',
          'colorHex': '#000000',
          'days': ['자습 9–18', '', '', '', '', '', ''],
        },
        {
          'id': 'b',
          'name': '학기',
          'periodLabel': '11월 1일 ~ 2월 28일 · 계약 기간',
          'colorHex': '#000000',
          'days': ['', ''],
        },
        {
          'id': 'c',
          'name': '모름',
          'periodLabel': '아무 글',
          'colorHex': '#000000',
          'days': <String>[],
        },
      ],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    final ts = AppState.initial().mergePersisted(j).templates;
    expect(
      (ts[0].startDay, ts[0].endDay, ts[0].note),
      (
        StudyDateUtils.dayIndexFromIso('2026-12-20'),
        StudyDateUtils.dayIndexFromIso('2027-02-28'),
        '',
      ),
    );
    final y = DateTime.fromMillisecondsSinceEpoch(AppClock.nowMs()).year;
    expect(
      (ts[1].startDay, ts[1].endDay, ts[1].note, ts[1].days.length),
      (
        StudyDateUtils.dayIndexFromIso('$y-11-01'),
        StudyDateUtils.dayIndexFromIso('${y + 1}-02-28'),
        '계약 기간',
        7,
      ),
    );
    expect((ts[2].startDay == ts[2].endDay, ts[2].note), (true, '아무 글'));
    expect(migrateAppStateJson(Map.of(j)), j);
  });

  test('v19 → v20: 포모도로 모드를 휴식 토글로(무중단 → 끔, 사이클·없음 → 켬)', () {
    for (final (mode, on) in [('inf', false), ('cycle', true), (null, true)]) {
      final j = migrateAppStateJson({'schemaVersion': 19, 'pomoMode': ?mode});
      expect(j.containsKey('pomoMode'), isFalse);
      expect(j['pomoBreak'], on, reason: '$mode');
      expect(j['schemaVersion'], AppState.schemaVersion);
      expect(AppState.initial().mergePersisted(j).pomoBreak, on);
      expect(migrateAppStateJson(Map.of(j)), j);
    }
    // 저장하면 새 키만
    final saved = AppState.initial().toPersistJson();
    expect(saved.containsKey('pomoMode'), isFalse);
    expect(saved['pomoBreak'], isTrue);
    expect(saved['examView'], ExamView.bar.key);
  });

  test('v20 → v21: 주 단위 7칸 열(wideSevenLanes)을 열별 칸 수 7로, 나머지는 기본', () {
    final j = migrateAppStateJson({
      'schemaVersion': 20,
      'wideSevenLanes': {'a': true, 'b': false},
    });
    expect(j.containsKey('wideSevenLanes'), isFalse);
    expect(j['laneCells'], {'a': 7});
    expect(j['schemaVersion'], AppState.schemaVersion);
    final st = AppState.initial().mergePersisted(j);
    expect((st.laneCellsOf('a'), st.laneCellsOf('b')), (7, 3));
    expect(st.infiniteAnchorLine, 0);
    expect(migrateAppStateJson(Map.of(j)), j);
    // 1·3·7이 아닌 값은 버리고, 기준점은 음수가 될 수 없다
    final bad = AppState.initial().mergePersisted({
      'schemaVersion': AppState.schemaVersion,
      'infiniteLaneCells': 5,
      'laneCells': {'a': 2, 'b': 1},
      'infiniteAnchorLine': -4,
    });
    expect(bad.infiniteLaneCells, 3);
    expect(bad.laneCells, {'b': 1});
    expect(bad.infiniteAnchorLine, 0);
    // 저장하면 새 키
    final saved = AppState.initial().toPersistJson();
    expect(saved.containsKey('wideSevenLanes'), isFalse);
    expect(saved['infiniteLaneCells'], 3);
    expect(saved['infiniteAnchorLine'], 0);
  });

  test('v21 → v22: 계획 시각은 없음(null), 보기 설정은 기본값', () {
    final bar = {
      'id': 'b',
      'laneId': 'l',
      'title': 't',
      'kind': '투두',
      'startDay': 1,
      'endDay': 3,
    };
    final j = migrateAppStateJson({
      'schemaVersion': 21,
      'bars': [bar],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    // v27에서 시각 칸(startMin·endMin)은 일시로 옮기며 없어진다
    expect((j['bars'] as List).single, bar);
    expect(migrateAppStateJson(Map.of(j)), j);
    final st = AppState.initial().mergePersisted(j);
    expect(st.bars.single.isTimed, isFalse);
    expect(st.calendarShow, CalendarShow.both);
    expect(st.calendarOverlay, isFalse);
    expect(st.ganttOpen, isEmpty);
    // 저장·불러오기: 일시와 보기 설정이 그대로
    final s0 = StudyDateUtils.epochMsAt(1, 9 * 60);
    final timed = PlanBar.fromJson({
      ...bar,
      'startMs': s0,
      'endMs': s0 + 3600000,
    }, st.dayOf);
    final st2 = st.copyWith(
      bars: [timed],
      calendarShow: CalendarShow.records,
      calendarOverlay: true,
      ganttOpen: {'A:x'},
    );
    final back = AppState.initial().mergePersisted(st2.toPersistJson());
    expect(
      (back.bars.single.startMs, back.bars.single.endMs),
      (s0, s0 + 3600000),
    );
    expect(back.bars.single.startDay, st.dayOf(s0));
    expect(back.calendarShow, CalendarShow.records);
    expect(back.calendarOverlay, isTrue);
    expect(back.ganttOpen, {'A:x'});
    // 일시가 하나만 있으면 버림
    expect(
      PlanBar.fromJson({...bar, 'startMs': s0}, st.dayOf).isTimed,
      isFalse,
    );
  });

  test('v32 → v33: 줄 색이 영역 색과 같으면 따라가는 줄, 다르면 따로 정한 줄', () {
    final j = migrateAppStateJson({
      'schemaVersion': 32,
      'nodes': [
        <String, dynamic>{
          'id': 'A:x',
          'name': 'x',
          'createdAtMs': 0,
          'colorHex': '#112233',
        },
        <String, dynamic>{
          'id': 'a',
          'parentId': 'A:x',
          'name': 'a',
          'createdAtMs': 0,
        },
        <String, dynamic>{
          'id': 'b',
          'parentId': 'a',
          'name': 'b',
          'createdAtMs': 0,
        },
        <String, dynamic>{'id': 'A:y', 'name': 'y', 'createdAtMs': 0},
        <String, dynamic>{
          'id': 'c',
          'parentId': 'A:y',
          'name': 'c',
          'createdAtMs': 0,
        },
      ],
      'lanes': [
        <String, dynamic>{'id': 'a', 'shortLabel': 'a', 'colorHex': '#112233'},
        <String, dynamic>{'id': 'b', 'shortLabel': 'b', 'colorHex': '#445566'},
        <String, dynamic>{
          'id': 'c',
          'shortLabel': 'c',
          'colorHex': LaneTarget.fallbackColorHex.toLowerCase(),
        },
      ],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(migrateAppStateJson(Map.of(j)), j);
    expect(
      [for (final l in j['lanes'] as List) l['ownColor']],
      [false, true, false],
    );
    final st = AppState.initial().mergePersisted(j);
    final back = AppState.initial().mergePersisted(st.toPersistJson());
    expect([for (final l in back.lanes) l.ownColor], [false, true, false]);
  });

  test('v31 → v32: 루틴 요일 규칙을 요일 집합으로, 저장·불러오기 그대로', () {
    final j = migrateAppStateJson({
      'schemaVersion': 31,
      'routines': [
        <String, dynamic>{'id': 'a', 'title': 'A', 'dayRule': '매일'},
        <String, dynamic>{'id': 'b', 'title': 'B', 'dayRule': '평일'},
        <String, dynamic>{'id': 'c', 'title': 'C', 'dayRule': '주말'},
        <String, dynamic>{'id': 'd', 'title': 'D'},
      ],
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(migrateAppStateJson(Map.of(j)), j);
    final st = AppState.initial().mergePersisted(j);
    expect(
      [for (final r in st.routines) r.weekdays],
      [
        RoutineEntry.everyDay,
        RoutineEntry.weekdayDays,
        RoutineEntry.weekendDays,
        RoutineEntry.everyDay,
      ],
    );
    // 평일 루틴: 월(0)은 하고 토(5)는 안 함
    expect(st.routines[1].isActiveOnDay(7), isTrue);
    expect(st.routines[1].isActiveOnDay(12), isFalse);
    final back = AppState.initial().mergePersisted(st.toPersistJson());
    expect(
      [for (final r in back.routines) r.weekdays],
      [for (final r in st.routines) r.weekdays],
    );
  });

  test('v30 → v31: 대시보드 비교 대상은 비어 있고 저장·불러오기 그대로', () {
    final j = migrateAppStateJson({'schemaVersion': 30});
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j['dashboardCompare'], isEmpty);
    expect(migrateAppStateJson(Map.of(j)), j);
    final st = AppState.initial().mergePersisted(j);
    expect(st.dashboardCompare, isEmpty);
    final back = AppState.initial().mergePersisted(
      st.copyWith(dashboardCompare: {'w': 'previous'}).toPersistJson(),
    );
    expect(back.dashboardCompare, {'w': 'previous'});
  });

  test('v29 → v30: 플래너 보기·보기마다 단위, 고정한 첫 화면 이름 옮김, 저장·불러오기 그대로', () {
    final j = migrateAppStateJson({
      'schemaVersion': 29,
      'infiniteUnit': 'month',
      'pinnedPlannerMain': 'calendar',
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j['pinnedPlannerMain'], 'planner');
    expect(migrateAppStateJson(Map.of(j)), j);
    final st = AppState.initial().mergePersisted(j);
    expect(st.plannerView, PlannerView.infinite);
    expect(st.infiniteUnit, PlannerUnit.month);
    expect(st.calendarUnit, PlannerUnit.month);
    expect(st.ganttUnit, PlannerUnit.day);
    expect(st.calendarViewMode, CalendarViewMode.infinite);
    // 영역 관리로 고정한 값은 그대로
    expect(
      migrateAppStateJson({
        'schemaVersion': 29,
        'pinnedPlannerMain': 'areas',
      })['pinnedPlannerMain'],
      'areas',
    );
    final back = AppState.initial().mergePersisted(
      st
          .copyWith(
            plannerView: PlannerView.calendar,
            calendarUnit: PlannerUnit.week,
            ganttUnit: PlannerUnit.year,
          )
          .toPersistJson(),
    );
    expect(back.plannerView, PlannerView.calendar);
    expect(back.calendarUnit, PlannerUnit.week);
    expect(back.ganttUnit, PlannerUnit.year);
    expect(back.infiniteUnit, PlannerUnit.month);
    expect(back.calendarViewMode, CalendarViewMode.week);
  });

  test('v28 → v29: 본 안내는 비어 있고 저장·불러오기 그대로', () {
    final j = migrateAppStateJson({'schemaVersion': 28});
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j['seenCoachmarks'], isEmpty);
    expect(migrateAppStateJson(Map.of(j)), j);
    final st = AppState.initial().mergePersisted(j);
    expect(st.seenCoachmarks, isEmpty);
    final back = AppState.initial().mergePersisted(
      st.copyWith(seenCoachmarks: ['infinite']).toPersistJson(),
    );
    expect(back.seenCoachmarks, ['infinite']);
  });

  test('v27 → v28: 목표 그래프 영역은 비어 있고(첫 영역을 고름) 저장·불러오기 그대로', () {
    final j = migrateAppStateJson({'schemaVersion': 27});
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j.containsKey('goalGraphAreaId'), isTrue);
    expect(j['goalGraphAreaId'], isNull);
    expect(migrateAppStateJson(Map.of(j)), j);
    final st = AppState.initial().mergePersisted(j);
    expect(st.goalGraphAreaId, isNull);
    final back = AppState.initial().mergePersisted(
      st.copyWith(goalGraphAreaId: 'r:x').toPersistJson(),
    );
    expect(back.goalGraphAreaId, 'r:x');
  });

  test('v22 → v23: 줄 parts를 트리로(줄·중간 노드는 머리줄에 보이기, 다른 이름은 줄인 이름)', () {
    Map<String, dynamic> node(String id, String? parent, String name) => {
      'id': id,
      'parentId': parent,
      'name': name,
    };
    final j = migrateAppStateJson({
      'schemaVersion': 22,
      'nodes': [
        node('A:수능', null, '수능'),
        node('y28', 'A:수능', '28학년도 수능'),
        node('m', 'y28', '수학'),
        node('math', 'm', '개념 학습'),
        node('eng', 'y28', '영어'),
        node('A:운동', null, '운동'),
        node('gym', 'A:운동', '근력'),
      ],
      'lanes': [
        {
          'id': 'math',
          'shortLabel': '수학 개념',
          'colorHex': '#000000',
          'parts': ['수능', '28학년도', '수학 개념'],
        },
        {
          'id': 'eng',
          'shortLabel': '영어',
          'colorHex': '#000000',
          'parts': ['수능', '28학년도', '영어'],
        },
        {
          'id': 'gym',
          'shortLabel': '근력',
          'colorHex': '#000000',
          'parts': ['운동', '근력'],
        },
      ],
      'collapsedColumns': {'M:수능/28학년도': true, 'L:eng': true},
      'infiniteHeaderLines': 3,
    });
    expect(j['schemaVersion'], AppState.schemaVersion);
    expect(j.containsKey('infiniteHeaderLines'), isFalse);
    for (final l in j['lanes'] as List) {
      expect((l as Map).containsKey('parts'), isFalse);
    }
    final t = NodeTree([
      for (final n in j['nodes'] as List)
        TreeNode.fromJson(n as Map<String, dynamic>),
    ]);
    // 줄과 중간(28학년도)은 보이고, 그 사이 '수학'은 숨김
    expect(
      [
        for (final n in t.nodes)
          if (n.inHeader) n.id,
      ],
      ['y28', 'math', 'eng', 'gym'],
    );
    expect(t.nodeOf('y28')!.headerName, '28학년도');
    expect(t.nodeOf('math')!.headerName, '수학 개념');
    expect(t.nodeOf('eng')!.shortName, isNull, reason: '이름이 같으면 줄인 이름 없음');
    expect(j['collapsedColumns'], {'N:y28': true, 'L:eng': true});
    expect(migrateAppStateJson(Map.of(j)), j);
    // 불러오기·저장해도 그대로
    final st = AppState.initial().mergePersisted(j);
    expect(st.tree.nodeOf('y28')!.inHeader, isTrue);
    final back = AppState.initial().mergePersisted(st.toPersistJson());
    expect(back.tree.nodeOf('math')!.shortName, '수학 개념');
  });

  group('v39 → v40 간격 복습 알림 시각', () {
    test('예전 자료는 그때 쓰던 일일 복습 알림 시각과 같게', () {
      final j = migrateAppStateJson({
        'schemaVersion': 39,
        'dailyReviewMinute': 22 * 60 + 30,
        'weeklyReviewMinute': 8 * 60,
      });
      expect(j['schemaVersion'], AppState.schemaVersion);
      expect(j['intervalReviewMinute'], 22 * 60 + 30);
      expect(j['dailyReviewMinute'], 22 * 60 + 30);
      expect(j['weeklyReviewMinute'], 8 * 60);
    });

    test('이미 값이 있으면 그대로, 다시 옮겨도 같음', () {
      final once = migrateAppStateJson({
        'schemaVersion': 39,
        'intervalReviewMinute': 7 * 60,
        'dailyReviewMinute': 21 * 60,
      });
      expect(once['intervalReviewMinute'], 7 * 60);
      expect(migrateAppStateJson(once), once);
    });
  });
}
