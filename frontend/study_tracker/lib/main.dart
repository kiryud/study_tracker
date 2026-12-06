import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'core/extensions/context_extensions.dart';
import 'feature/local/provider/app_state_provider.dart';
import 'ui/widget/common/truncated_text_reveal.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      locale: DevicePreview.locale(context),
      builder: (context, child) => DevicePreview.appBuilder(
        context,
        MinWidthFrame(
          child: TruncatedTextReveal(child: child ?? const SizedBox.shrink()),
        ),
      ),
      themeMode: themeMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}
