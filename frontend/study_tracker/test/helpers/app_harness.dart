import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/config/api_host_url.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/feature/remote/provider/auth_provider.dart';
import 'package:study_tracker/feature/remote/service/auth_api_service.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';

import '../flutter_test_config.dart';

/// 앱을 예시 데이터로 띄운 테스트 하네스. 시계는 [advance]로만 흐른다.
class AppHarness {
  AppHarness._(this.t, this.container);

  final WidgetTester t;
  final ProviderContainer container;

  /// 동기화 서버가 없는 환경: 가입·로그인은 받아 주되 토큰은 주지 않고(계정의
  /// uuid는 앱이 아이디로 정한다), 그 밖의 요청은 모두 503.
  /// 2026-12-16까지는 모든 요청이 503이었고 앱이 기기에서 계정을 지어내
  /// 들여보냈다. 그 동작을 없애면서(decisions.md 2026-12-16 로그인) 로그인이
  /// 필요한 테스트가 같은 계정(토큰 없음)으로 들어가도록 바꿨다.
  static List<Override> get offlineServer => [
    authApiServiceProvider.overrideWithValue(
      AuthApiService(
        client: MockClient(
          (req) async => switch (req.url.toString()) {
            final u when u == ApiHostUrl.loginUrl => http.Response('{}', 200),
            final u when u == ApiHostUrl.signupUrl => http.Response('{}', 201),
            _ => http.Response('', 503),
          },
        ),
      ),
    ),
  ];
  static int _now = fixedTestNowMs;
  static int _mono = fixedTestMonoMs;

  AppStateNotifier get n => container.read(appStateProvider.notifier);
  AppState get st => container.read(appStateProvider);

  static Future<AppHarness> launch(
    WidgetTester t, {
    Size size = const Size(390, 844),
    Map<String, Object> prefs = const {},
    List<Override>? overrides,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    _now = fixedTestNowMs;
    _mono = fixedTestMonoMs;
    AppClock.nowMs = () => _now;
    AppClock.monoMs = () => _mono;
    addTearDown(() => resetTestClock());
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    appRouter.go(AppPage.home.path);
    await t.pumpWidget(
      ProviderScope(
        overrides: overrides ?? offlineServer,
        child: const StudyTrackerApp(),
      ),
    );
    await settle(t);
    final c = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    );
    return AppHarness._(t, c);
  }

  static Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// 실제 시계와 앱 틱을 함께 [ms]만큼 흘린다(앱이 켜져 있는 동안).
  Future<void> advance(int ms, {int stepMs = 250}) async {
    var left = ms;
    while (left > 0) {
      final step = left < stepMs ? left : stepMs;
      _now += step;
      _mono += step;
      await t.pump(Duration(milliseconds: step));
      left -= step;
    }
  }

  /// 앱 틱 없이 시간만 [ms]만큼(앱이 멈춰 있던 동안). 단조 시계도 흐른다.
  void jumpWallClock(int ms) {
    _now += ms;
    _mono += ms;
  }

  /// 사용자가 기기 시각을 [ms]만큼 바꿈(단조 시계는 그대로)
  void setDeviceTimeBy(int ms) => _now += ms;

  /// 기기를 다시 켬: 부팅 식별값이 바뀌고 단조 시계가 0부터
  void reboot() {
    _mono = 0;
    final boot = BootId.exact('test-boot-${_now.toRadixString(36)}');
    AppClock.bootId = () => boot;
  }

  int get wallNow => _now;

  /// 앱을 끄고(저장소는 그대로) 다시 연다. 시계는 이어서 흐른다.
  Future<AppHarness> relaunch() async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    appRouter.go(AppPage.home.path);
    await t.pumpWidget(
      ProviderScope(overrides: offlineServer, child: const StudyTrackerApp()),
    );
    await settle(t);
    final c = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    );
    return AppHarness._(t, c);
  }

  Future<void> dispose() async {
    appRouter.go(AppPage.home.path);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }
}
