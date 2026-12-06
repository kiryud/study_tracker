import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/models/seed_data.dart';

class TestData {
  const TestData._();

  /// 예시 줄. 영역·경로는 트리에서 계산하므로 예시 트리를 붙여 준다.
  static List<LaneTarget> sampleLanes() {
    final tree = NodeTree(SeedData.defaultNodes());
    return [for (final l in SeedData.defaultLanes()) l.withTree(tree)];
  }
}
