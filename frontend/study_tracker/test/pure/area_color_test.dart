// issues_1208b AG: 영역 색 자동 배정
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/area_color.dart';

void main() {
  const p = ['#AA0000', '#00AA00', '#0000AA'];

  test('쓰이지 않은 첫 팔레트 색(대소문자 무시)', () {
    expect(autoAreaColorHex(p, []), '#AA0000');
    expect(autoAreaColorHex(p, ['#aa0000', null]), '#00AA00');
    expect(autoAreaColorHex(p, ['#AA0000', '#00AA00']), '#0000AA');
  });

  test('모두 쓰였으면 가장 적게 쓰인 색(같으면 앞쪽)', () {
    expect(
      autoAreaColorHex(p, ['#AA0000', '#AA0000', '#00AA00', '#0000AA']),
      '#00AA00',
    );
    expect(autoAreaColorHex(p, ['#AA0000', '#00AA00', '#0000AA']), '#AA0000');
  });
}
