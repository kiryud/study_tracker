import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<AppStateNotifier> _launch(WidgetTester t, double width) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(width, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  return ProviderScope.containerOf(
    t.element(find.byType(StudyTrackerApp)),
  ).read(appStateProvider.notifier);
}

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

/// [label] 탭 칸
Finder _cell(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(NavTabCell));

/// 탭 칸의 배경색·아이콘색·글자색
(Color?, Color?, Color?) _cellColors(WidgetTester t, String label) {
  final cell = _cell(label).first;
  final bg = t
      .widget<Material>(
        find.descendant(of: cell, matching: find.byType(Material)).first,
      )
      .color;
  final icon = t
      .widget<Icon>(find.descendant(of: cell, matching: find.byType(Icon)))
      .color;
  final text = t.widget<Text>(
    find.descendant(of: cell, matching: find.text(label)),
  );
  return (bg, icon, text.style?.color);
}

void _expectSelected(WidgetTester t, String label) {
  final (bg, icon, text) = _cellColors(t, label);
  expect(bg, AppColors.primaryColor, reason: '$label 선택 배경');
  expect(icon, AppColors.onPrimaryColor, reason: '$label 선택 아이콘');
  expect(text, AppColors.onPrimaryColor, reason: '$label 선택 글자');
}

void _expectUnselected(WidgetTester t, String label) {
  final (bg, icon, _) = _cellColors(t, label);
  expect(bg, Colors.transparent, reason: '$label 미선택 배경');
  expect(icon, isNot(AppColors.onPrimaryColor), reason: '$label 미선택 아이콘');
}

void main() {
  testWidgets('하단 내비: 선택 칸은 프라임 배경 + 흰 아이콘·글자', (t) async {
    final n = await _launch(t, 400);
    for (final tab in MainNavTab.values) {
      n.selectMainTab(tab);
      await _settle(t);
      for (final other in MainNavTab.values) {
        final cell = find.descendant(
          of: find.byType(NavTabBar).last,
          matching: _cell(other.label),
        );
        expect(cell, findsOneWidget, reason: '하단 내비 ${other.label}');
      }
      _expectSelected(t, tab.label);
      for (final other in MainNavTab.values.where((x) => x != tab)) {
        _expectUnselected(t, other.label);
      }
    }
    await _teardown(t);
  });
}
