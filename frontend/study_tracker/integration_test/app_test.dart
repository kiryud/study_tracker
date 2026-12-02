import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:study_tracker/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('study_tracker 통합 구동 스모크 테스트', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('대시보드'), findsWidgets);
  });
}
