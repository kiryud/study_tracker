import 'package:flutter/widget_previews.dart';
import 'app_theme.dart';

final class AppThemePreview extends Preview {
  const AppThemePreview({super.name, super.size})
    : super(theme: AppThemePreview.themeBuilder);

  static PreviewThemeData themeBuilder() => PreviewThemeData(
    materialLight: AppTheme.light,
    materialDark: AppTheme.dark,
  );
}
