import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/seed_data.dart';

class TestData {
  const TestData._();

  static List<LaneTarget> sampleLanes() => SeedData.defaultLanes();
}
