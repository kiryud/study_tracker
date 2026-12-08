import 'package:flutter/material.dart';
import '../../ui/pages/auth/auth_pages.dart';
import '../../ui/pages/auth/onboarding_page.dart';
import '../../ui/pages/dashboard/dashboard_page.dart';
import '../../ui/pages/notifications/notification_inbox_page.dart';
import '../../ui/pages/planner/area_and_templates_views.dart';
import '../../ui/pages/planner/planner_design_page.dart';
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
  plannerDesign,
}

extension AppPageExtension on AppPage {
  String get path => '/$name';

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
    .plannerDesign => const PlannerDesignPage(),
  };
}
