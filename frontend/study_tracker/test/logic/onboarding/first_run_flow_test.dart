// 기능: 첫 실행: 로그인 → 나에게 맞추기 → 대시보드
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 페이지와 연결 (최신).md:26
// 옮기기 전: test/first_run_test.dart
//
// 옮기기 전 머리말:
// 첫 실행 흐름(페이지와 연결 '처음 설치했을 때'): 로그인 → 나에게 맞추기 → 대시보드
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';
import 'package:study_tracker/ui/pages/auth/onboarding_page.dart';
import 'package:study_tracker/ui/widget/common/app_shell_scaffold.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _launch(WidgetTester t, {required bool empty}) {
  FirstRunGate.enabled = true;
  addTearDown(() => FirstRunGate.enabled = false);
  return AppHarness.launch(
    t,
    overrides: [
      ...AppHarness.offlineServer,
      if (empty)
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
    ],
  );
}

void main() {
  testWidgets('저장된 것이 없는 첫 실행: 로그인 화면이 먼저 뜬다', (t) async {
    final h = await _launch(t, empty: true);
    await AppHarness.settle(t);
    expect(h.st.needsFirstRun, isTrue);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('게스트로 시작하면 나에게 맞추기로 간다', (t) async {
    await _launch(t, empty: true);
    await AppHarness.settle(t);
    await t.tap(find.text('게스트로 시작하기'));
    await AppHarness.settle(t);
    expect(find.byType(OnboardingFitPage), findsOneWidget);
  });

  testWidgets('나에게 맞추기를 마치면 다시 가로채지 않는다', (t) async {
    final h = await _launch(t, empty: true);
    await AppHarness.settle(t);
    await h.n.applyOnboardingSettings(weekStart: h.st.weekStartDay);
    appRouter.go(AppPage.home.path);
    await AppHarness.settle(t);
    expect(h.st.needsFirstRun, isFalse);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('이미 쓰던 데이터(마침 표시가 없는 저장본)는 가로채지 않는다', (t) async {
    final h = await _launch(t, empty: false);
    await AppHarness.settle(t);
    expect(h.st.needsFirstRun, isFalse);
    expect(find.byType(HomePage), findsOneWidget);
  });
}
