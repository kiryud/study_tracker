import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/day_window.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';

import 'seed_file_io.dart' if (dart.library.js_interop) 'seed_file_web.dart';

/// 테스트용 예시 데이터. 앱과 같은 시드 파일(assets/seed/app_state_seed.json)을 읽는다.
/// 파일을 읽으므로 VM에서만 쓴다(웹에서도 도는 테스트가 쓰면 `skip: needsSeedFile`).
/// 시드 파일을 읽는 테스트의 `skip:` 값. 웹(Chrome) 테스트에서는 건너뛴다.
const Object needsSeedFile = kIsWeb ? '웹 테스트는 시드 파일을 읽을 수 없음' : false;

class TestData {
  const TestData._();

  static Map<String, dynamic>? _seed;

  /// 시드 JSON(앱 상태 저장 형식)
  static Map<String, dynamic> seedJson() => _seed ??=
      jsonDecode(readSeedFile('assets/seed/app_state_seed.json'))
          as Map<String, dynamic>;

  /// 처음 상태에 시드를 넣은 앱 상태
  static AppState seedState() => AppState.initial().mergePersisted(seedJson());

  /// 시드의 노드 트리
  static List<TreeNode> seedNodes() => seedState().nodes;

  /// 시드의 줄(영역·경로 계산 전)
  static List<LaneTarget> seedLanesRaw() => [
    for (final l in seedJson()['lanes'] as List)
      LaneTarget.fromJson(l as Map<String, dynamic>),
  ];

  /// 예시 줄. 영역·경로는 트리에서 계산하므로 예시 트리를 붙여 준다.
  static List<LaneTarget> sampleLanes() {
    final tree = NodeTree(seedNodes());
    return [for (final l in seedLanesRaw()) l.withTree(tree)];
  }
}

/// 하루 [day](하루 시작 시각 기준) 창 안의 시계 [s]~[e]('HH:MM') 일시 범위.
/// 끝이 시작보다 이르면 자정을 넘긴 범위.
EpochRange clockRange(AppState st, int day, String s, String e) {
  final w = DayWindow.of(st, day);
  final span = w.spanOfClock(
    StudyDateUtils.parseMinutesOfDay(s),
    StudyDateUtils.parseMinutesOfDay(e),
  );
  return (startMs: w.epochAt(span.s), endMs: w.epochAt(span.e));
}
