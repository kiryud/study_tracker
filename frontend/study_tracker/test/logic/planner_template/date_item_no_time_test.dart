import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/calendar_marks.dart';

void main() {
  test('AZ-3 날짜 항목에는 시각 종류가 없다(저장 형식: days·repeat만)', () {
    expect(
      () => DateItemWhen.fromJson({'kind': 'timed', 'startMs': 0, 'endMs': 1}),
      throwsFormatException,
    );
  });
}
