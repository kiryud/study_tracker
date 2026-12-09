// 기기에서 돌리는 입구(flutter test integration_test/flows_1210_test.dart -d <기기>).
// 기기에서는 실제 프로필 DB를 쓰므로 2026-12-10 조사에서는 돌리지 않았다.
// 평소에는 test/flows/flows_1210_test.dart로 돌린다.
import 'package:integration_test/integration_test.dart';

import 'flows_1210.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  flowsMain();
}
