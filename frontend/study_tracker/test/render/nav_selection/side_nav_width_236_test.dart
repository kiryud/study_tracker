// 기능: 왼쪽 서랍·레일: 폭, 하위 메뉴 선택
// 근거: 근거 못 찾음
// 옮기기 전: test/side_nav_fit_test.dart
//
// 옮기기 전 머리말:
// 가로 폰(heightCompact) 왼쪽 서랍: 가장 긴 줄 + 스페이스 한 칸만큼만 (2026-12-07 지시)
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/main.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader(AppTheme.fontFamily);
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('assets/fonts/NotoSansKR-$w.otf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> _launch(WidgetTester t, Size size, double scale) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

final _nav = find.byKey(const ValueKey('side_nav'));

void main() {
  setUpAll(_loadFonts);

  testWidgets('가로 폰이 아니면 그대로 236', (t) async {
    await _launch(t, const Size(1280, 700), 1.0);
    expect(t.getSize(_nav).width, 236);
    await _teardown(t);
  });
}
