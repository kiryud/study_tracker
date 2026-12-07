import 'dart:convert';
import 'dart:io';

import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';

/// 테스트용 예시 데이터. 앱과 같은 시드 파일(assets/seed/app_state_seed.json)을 읽는다.
class TestData {
  const TestData._();

  static Map<String, dynamic>? _seed;

  /// 시드 JSON(앱 상태 저장 형식)
  static Map<String, dynamic> seedJson() => _seed ??=
      jsonDecode(File('assets/seed/app_state_seed.json').readAsStringSync())
          as Map<String, dynamic>;

  /// 처음 상태에 시드를 넣은 앱 상태
  static AppState seedState() => AppState.initial().mergePersisted(seedJson());

  /// 시드의 노드 트리
  static List<TreeNode> seedNodes() => [
    for (final n in seedJson()['nodes'] as List)
      TreeNode.fromJson(n as Map<String, dynamic>),
  ];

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
