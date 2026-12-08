import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/korean_particle.dart';

void main() {
  test('을/를', () {
    expect(objectParticle('국어'), '를');
    expect(objectParticle('수학'), '을');
    expect(objectParticle('영어 듣기'), '를');
    expect(objectParticle('탐구1'), '을');
    expect(objectParticle('탐구2'), '를');
    expect(objectParticle('English'), '를');
  });

  test('로/으로', () {
    expect(directionParticle('국어'), '로');
    expect(directionParticle('수학'), '으로');
    expect(directionParticle('한국사 일'), '로', reason: 'ㄹ 받침은 로');
    expect(directionParticle('탐구1'), '로');
    expect(directionParticle('탐구3'), '으로');
  });
}
