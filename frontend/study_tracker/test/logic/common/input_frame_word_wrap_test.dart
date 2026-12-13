import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/allow_wrap.dart';

import '../../flutter_test_config.dart';

void main() {
  tearDown(resetTestClock);

  group('공통 틀', () {
    test('어절 단위 줄바꿈: 어절 안 글자 사이에만 줄바꿈 금지 문자', () {
      expect(keepWords('돼요 수량'), '돼⁠요 수⁠량');
      expect(keepWords(' 가\n나 '), ' 가\n나 ');
      expect(keepWords('a1 b'), 'a⁠1 b');
    });
  });
}
