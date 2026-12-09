// 시간식 계획의 '시간 양'이 분량으로 저장된다(뼈대 설계 '계획 종류': 날짜 + 시간 양)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/plan_hours.dart';

void main() {
  test('정수 시간은 시간 단위, 소수 시간은 분, 숫자가 없으면 분량 없음', () {
    expect(planHoursAmount('2'), (total: 2, unit: '시간'));
    expect(planHoursAmount('2시간'), (total: 2, unit: '시간'));
    expect(planHoursAmount('1.5'), (total: 90, unit: '분'));
    expect(planHoursAmount(''), (total: 0, unit: ''));
    expect(planHoursAmount('많이'), (total: 0, unit: ''));
    expect(planHoursAmount('0'), (total: 0, unit: ''));
  });
}
