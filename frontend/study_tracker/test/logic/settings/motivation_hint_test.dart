import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';

void main() {
  test('힌트 문장은 하나, 예시·인용 없음', () {
    expect(motivationQuoteHint, '노력하기로 한 이유를 적어주세요');
    expect(motivationQuoteHint.contains('예:'), isFalse);
    expect(motivationQuoteHint.contains('\n'), isFalse);
  });
}
