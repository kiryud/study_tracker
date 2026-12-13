// 기능: 저장 형식 v3 → v4: 기록·대상·측정 중
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:287, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:288, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:289, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:301, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:304, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:306
// 옮기기 전: test/hierarchy_timer_test.dart
//
// 옮기기 전 머리말:
// 다계층 타이머 (2026-12-07 지시): 한 번에 노드 하나만 잰다. 중간 노드도 잴 수
// 있고, 상위 노드 시간은 따로 재지 않고 그 노드와 자손 구간의 합이다.
// 재는 노드가 바뀌거나 일시정지하면 구간을 닫고 새로 연다.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import '../../helpers/test_data.dart';
import 'package:study_tracker/models/tracker_levels.dart';
import '../../flutter_test_config.dart';

extension on AppStateNotifier {}

void main() {
  tearDown(() => resetTestClock());

  group('v3 → v4 마이그레이션', () {
    Map<String, dynamic> v3({
      Map<String, dynamic>? run,
      Map<String, dynamic>? target,
    }) => {
      'schemaVersion': 3,
      'nodes': [for (final x in TestData.seedNodes()) x.toJson()],
      'trackerTarget': target ?? {'area': '수능', 'mid': '28학년도 수능'},
      'trackerLogs': [
        {
          'id': 'a',
          'startMs': 0,
          'endMs': 60000,
          'laneId': 'math',
          'area': '수능',
          'barId': 'b2',
        },
        {'id': 'b', 'startMs': 100, 'endMs': 200, 'area': '운동'},
        {'id': 'c', 'startMs': 300, 'endMs': 400},
      ],
      'activeRun': ?run,
    };

    test('기록: laneId → 같은 id 노드, area만 → 영역 루트, 세션마다 구간 하나', () {
      final j = migrateAppStateJson(v3());
      expect(j['schemaVersion'], AppState.schemaVersion);
      final logs = [
        for (final e in j['trackerLogs'] as List)
          TrackerLogEntry.fromJson(e as Map<String, dynamic>),
      ];
      expect(logs.map((r) => r.nodeId), ['math', 'A:운동', null]);
      expect(logs.map((r) => r.sessionId), ['a', 'b', 'c']);
      expect(logs.first.barId, 'b2');
      for (final e in j['trackerLogs'] as List) {
        expect((e as Map).containsKey('laneId'), isFalse);
        expect(e.containsKey('area'), isFalse);
      }
    });

    test('대상: area+mid → 영역 아래 그 이름 노드, laneId → 그 노드', () {
      final mid = migrateAppStateJson(v3());
      expect(
        TrackerTarget.fromJson(
          mid['trackerTarget'] as Map<String, dynamic>,
        ).nodeId,
        'n28',
      );
      final lane = migrateAppStateJson(
        v3(target: {'laneId': 'mathp', 'area': '수능', 'barId': 'b9'}),
      );
      final tg = TrackerTarget.fromJson(
        lane['trackerTarget'] as Map<String, dynamic>,
      );
      expect((tg.nodeId, tg.barId), ('mathp', 'b9'));
    });

    test('측정 중이던 것: 하위 대상은 버리고 지금까지를 구간 하나로', () {
      final running = migrateAppStateJson(
        v3(
          target: {'laneId': 'math'},
          run: {
            'startMs': 1000,
            'paused': false,
            'children': [
              {'laneId': 'mathp', 'startMs': 2000, 'pauseAccAtStartMs': 0},
            ],
          },
        ),
      );
      final r = ActiveTimerRun.fromJson(
        running['activeRun'] as Map<String, dynamic>,
      );
      expect((running['activeRun'] as Map).containsKey('children'), isFalse);
      expect(r.openSegStart, 1000);
      expect(r.segments, isEmpty);

      final paused = migrateAppStateJson(
        v3(
          target: {'laneId': 'math'},
          run: {
            'startMs': 1000,
            'paused': true,
            'pausedAtMs': 61000,
            'pauses': 1,
          },
        ),
      );
      final p = ActiveTimerRun.fromJson(
        paused['activeRun'] as Map<String, dynamic>,
      );
      expect(p.segments.single.nodeId, 'math');
      expect(p.segments.single.seconds, 60);
      expect(p.openSegStart, isNull);
    });

    test('다시 돌려도 같고, 불러오면 노드 경로로 보임', () {
      final once = migrateAppStateJson(
        v3(run: {'startMs': 1, 'paused': false}),
      );
      final twice = migrateAppStateJson(
        jsonDecode(jsonEncode(once)) as Map<String, dynamic>,
      );
      expect(jsonEncode(twice), jsonEncode(once));
      final st = AppState.initial().mergePersisted(v3());
      expect(st.formatTargetPath(st.trackerTarget), '수능 › 28학년도 수능');
      expect(st.nodePath('A:운동'), '운동');
    });

    test('트리 계산: 노드 총 시간 = 그 노드와 자손 구간 합', () {
      final tree = NodeTree(TestData.seedNodes());
      const segs = [
        TimerSegment(nodeId: 'math', startMs: 0, endMs: 60000),
        TimerSegment(nodeId: 'n_math', startMs: 60000, endMs: 90000),
        TimerSegment(nodeId: 'gym', startMs: 90000, endMs: 100000),
        TimerSegment(startMs: 100000, endMs: 200000),
      ];
      expect(secondsUnder(tree, segs, 'n_math'), 90);
      expect(secondsUnder(tree, segs, 'math'), 60);
      expect(secondsUnder(tree, segs, 'A:수능'), 90);
      expect(secondsUnder(tree, segs, 'A:운동'), 10);
    });
  });
}
