import 'package:flutter/material.dart';
import '../../ui/pages/auth/auth_pages.dart';
import '../../ui/pages/dashboard/dashboard_page.dart';
import '../../ui/pages/notifications/notification_inbox_page.dart';
import '../../ui/pages/planner/area_and_templates_views.dart';
import '../../ui/pages/settings/settings_pages.dart';
import '../../ui/widget/common/app_shell_scaffold.dart';

enum AppPage {
  home,
  login,
  signup,
  findAccount,
  onboarding,
  settings,
  dashboardSettings,
  profile,
  syncPage,
  specialList,
  notifications,
}

extension AppPageExtension on AppPage {
  String get path => '/$name';

  /// 로그인·가입·계정 찾기 화면
  bool get isAuth => this == .login || this == .signup || this == .findAccount;

  Widget get page => switch (this) {
    .home => const HomePage(),
    .login => const LoginPage(),
    .signup => const SignupPage(),
    .findAccount => const FindAccountPage(),
    .onboarding => const OnboardingFitPage(),
    .settings => const SettingsPage(),
    .dashboardSettings => const DashboardSettingsPage(),
    .profile => const ProfilePage(),
    .syncPage => const SyncPage(),
    .specialList => const SpecialListPage(),
    .notifications => const NotificationInboxPage(),
  };
}
