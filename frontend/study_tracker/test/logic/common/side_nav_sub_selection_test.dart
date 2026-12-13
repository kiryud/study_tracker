// 기능: 좌측 내비: 하위 메뉴 선택 칠하기와 누르는 범위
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
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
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

  testWidgets('하위 메뉴 선택: 글자 둘레(±6)만 칠하고 들여쓰기 빈자리는 안 칠함, 줄 전체를 눌러도 감', (
    t,
  ) async {
    await _launch(t, const Size(1280, 800), 1.0);
    final c = Theme.of(t.element(_nav)).extension<AppColors>()!;
    final nav = t.getRect(_nav);
    final n = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider.notifier);
    n.selectMainTab(.tracker);
    n.setTrackerSubTab(.pomo);
    await t.pump(const Duration(milliseconds: 300));

    Finder pill(String label) => find.descendant(
      of: _nav,
      matching: find.byKey(ValueKey('sub_row_pill_$label')),
    );
    final sel = pill('포모도로');
    expect(t.widget<Material>(sel).color, c.pri);
    final pr = t.getRect(sel);
    final text = t.getRect(
      find.descendant(of: sel, matching: find.text('포모도로')),
    );
    expect(pr.left, closeTo(text.left - 6, 0.5));
    expect(pr.right, closeTo(text.right + 6, 0.5));
    expect(
      text.left - nav.left,
      closeTo(8 + 48, 0.5),
      reason: '글자는 위 메뉴 이름과 같은 자리',
    );
    // 같은 줄의 들여쓰기 자리(알약 왼쪽)에는 선택 색을 칠한 상자가 없다
    final colored = find.descendant(
      of: _nav,
      matching: find.byWidgetPredicate(
        (w) =>
            (w is Material && w.color == c.pri) ||
            (w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == c.pri),
      ),
    );
    for (final e in colored.evaluate()) {
      final r = t.getRect(find.byWidget(e.widget));
      if (r.center.dy < pr.top || r.center.dy > pr.bottom) continue;
      expect(
        r.left,
        greaterThanOrEqualTo(pr.left - 0.5),
        reason: '들여쓰기 자리에 색 없음',
      );
    }
    expect(t.widget<Material>(pill('스톱워치')).color, Colors.transparent);

    // 알약 밖(들여쓰기 빈자리)을 눌러도 그 하위 메뉴로 간다
    final sw = t.getRect(pill('스톱워치'));
    await t.tapAt(Offset(nav.left + 20, sw.center.dy));
    await t.pump(const Duration(milliseconds: 300));
    expect(
      ProviderScope.containerOf(
        t.element(find.byType(StudyTrackerApp)),
      ).read(appStateProvider).trackerSubTab,
      TrackerSubTab.stopwatch,
    );
    await _teardown(t);
  });
}
