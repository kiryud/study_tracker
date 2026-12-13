import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

void main() {
  test('원판: 별은 눈금 자리 위, 별 바깥 끝 = 눈금 바깥 끝, 칸 맞춤이면 눈금 지름 = 칸', () {
    expect(
      PomodoroDiscWidget.starRing + PomodoroDiscWidget.starHalf,
      PomodoroDiscWidget.tickOuter,
    );
    expect(
      PomodoroDiscWidget.starRing - PomodoroDiscWidget.starHalf,
      lessThanOrEqualTo(6),
      reason: '별이 눈금 안쪽 끝(r+6)까지 덮음',
    );
    expect(PomodoroDiscWidget.tickDiameter(300, fitTicks: true), 300);
  });
}
