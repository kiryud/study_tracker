import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'core/extensions/context_extensions.dart';
import 'core/utils/monotonic_clock.dart';
import 'feature/local/provider/app_state_provider.dart';
import 'ui/widget/common/platform_bridge_host.dart';
import 'ui/widget/common/resume_clock_refresh.dart';
import 'ui/widget/common/truncated_text_reveal.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 측정 시계의 기준(단조 시계·부팅 식별값)을 플랫폼에서 받아 둔다
  await MonotonicClock.instance.sync();
  // 웹 디버그 빌드(DDC)는 라이브러리를 처음 쓰는 순간 불러온다. 아이콘 수천 개짜리
  // Lucide를 깊은 위젯 빌드 도중 처음 불러오면 브라우저 스택이 넘쳐
  // (StackOverflowError) 화면이 깨지므로, 시작할 때 얕은 곳에서 미리 불러 둔다.
  assert(LucideIcons.panelLeft.codePoint > 0);
  const enableDevicePreview = bool.fromEnvironment(
    'DEVICE_PREVIEW',
    defaultValue: false,
  );

  runApp(
    ProviderScope(
      child: DevicePreview(
        enabled: !kReleaseMode && enableDevicePreview,
        builder: (context) => const StudyTrackerApp(),
      ),
    ),
  );
}

class StudyTrackerApp extends ConsumerWidget {
  const StudyTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeSetting = ref.watch(
      appStateProvider.select((s) => s.themeSetting),
    );
    final themeMode = switch (themeSetting) {
      .system => ThemeMode.system,
      .light => ThemeMode.light,
      .dark => ThemeMode.dark,
    };

    return MaterialApp.router(
      title: 'study_tracker',
      debugShowCheckedModeBanner: false,
      // 한국어만(기본 위젯 문구도 한국어). DevicePreview가 고른 언어가 있어도
      // 지원 언어가 한국어뿐이라 한국어로 맞춰진다.
      locale: DevicePreview.locale(context) ?? const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => DevicePreview.appBuilder(
        context,
        MinWidthFrame(
          child: ResumeClockRefresh(
            child: PlatformBridgeHost(
              child: TruncatedTextReveal(
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
      // 웹·데스크톱(DevicePreview 포함)에서 마우스로 끌어도 스크롤되게
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      themeMode: themeMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}
