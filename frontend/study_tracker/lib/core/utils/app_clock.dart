/// 앱의 지금 시각(epoch ms). 화면·로직은 DateTime.now() 대신 이것을 쓴다.
/// 테스트는 `test/flutter_test_config.dart`에서 [nowMs]를 고정한다.
abstract final class AppClock {
  static int Function() nowMs = () => DateTime.now().millisecondsSinceEpoch;
}
