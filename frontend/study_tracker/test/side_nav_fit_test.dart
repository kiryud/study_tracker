// 가로 폰(heightCompact) 왼쪽 서랍: 가장 긴 줄 + 스페이스 한 칸만큼만 (2026-12-07 지시)
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

/// 메뉴·하위 메뉴 이름 전부
final _mainLabels = {for (final v in MainNavTab.values) v.label, '설정'};
final _subLabels = {
  for (final v in TrackerSubTab.values) v.label,
  for (final v in PlannerSubTab.values) v.label,
  for (final v in AnalysisSubTab.values) v.label,
};

double _width(String text, TextStyle style, TextScaler scaler) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();
  final w = tp.width;
  tp.dispose();
  return w;
}

/// 서랍 안에 지금 그려진 이름 줄: 이름 → (굵게 잰 폭, 받은 칸 폭, 이름 뒤 여백)
/// 이름 뒤 여백 = 칸 폭 - 굵게 잰 폭 (+ 하위 줄은 오른쪽 안쪽 여백)
Map<String, ({double text, double slot, double gap, double space})> _rows(
  WidgetTester t,
) {
  final out =
      <String, ({double text, double slot, double gap, double space})>{};
  for (final e
      in find
          .descendant(of: _nav, matching: find.byType(RichText))
          .evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final label = p.text.toPlainText();
    final isSub = _subLabels.contains(label) && !_mainLabels.contains(label);
    if (!isSub && !_mainLabels.contains(label)) continue;
    final style = p.text.style!.copyWith(fontWeight: FontWeight.w600);
    final text = _width(label, style, p.textScaler);
    final space = _width(' ', style, p.textScaler);
    final slot = p.constraints.maxWidth;
    var gap = slot - text;
    if (isSub) {
      // 하위 줄: Container 오른쪽 안쪽 여백까지가 이름 뒤 여백
      final box = t.renderObject<RenderBox>(
        find
            .ancestor(
              of: find.byWidget(e.widget),
              matching: find.byType(Container),
            )
            .first,
      );
      final pos = p.localToGlobal(Offset.zero);
      gap = box.localToGlobal(Offset(box.size.width, 0)).dx - pos.dx - text;
    }
    out[label] = (text: text, slot: slot, gap: gap, space: space);
  }
  return out;
}

void main() {
  setUpAll(_loadFonts);

  for (final size in const [Size(844, 390), Size(740, 360)]) {
    for (final scale in const [1.0, 1.3]) {
      final name = '${size.width.toInt()}x${size.height.toInt()} s=$scale';
      testWidgets('가로 폰 $name: 이름은 안 잘리고, 가장 긴 줄 뒤 여백이 스페이스 한 칸', (t) async {
        await _launch(t, size, scale);
        // 가로 폰은 아이콘 레일로 시작, 펼치면 맞춘 폭
        expect(t.getSize(_nav).width, 60, reason: '처음엔 접힌 레일');
        await t.tap(find.byTooltip('메뉴 펼치기'));
        for (var i = 0; i < 3; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final navW = t.getSize(_nav).width;
        expect(navW, lessThan(236), reason: '태블릿 폭보다 좁아짐');

        // 서랍 목록을 위·아래로 보며 모든 줄을 모은다
        final rows = _rows(t);
        for (var i = 0; i < 10; i++) {
          await t.drag(
            find.descendant(of: _nav, matching: find.byType(Scrollable)).first,
            const Offset(0, -100),
          );
          await t.pump(const Duration(milliseconds: 300));
          rows.addAll(_rows(t));
        }
        expect(rows.keys.toSet(), {..._mainLabels, ..._subLabels});

        for (final MapEntry(key: label, value: r) in rows.entries) {
          expect(r.text, lessThanOrEqualTo(r.slot + 0.01), reason: '$label 잘림');
          expect(
            r.gap,
            greaterThanOrEqualTo(r.space - 0.01),
            reason: '$label 뒤 여백',
          );
        }
        // 가장 빡빡한 줄: 스페이스 한 칸 + 올림·테두리(1.5 이내)
        final tight = rows.values.map((r) => r.gap - r.space).reduce(math.min);
        expect(tight, inInclusiveRange(-0.01, 1.5));
        await _teardown(t);
      });
    }
  }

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

  testWidgets('가로 폰이 아니면 그대로 236', (t) async {
    await _launch(t, const Size(1280, 700), 1.0);
    expect(t.getSize(_nav).width, 236);
    await _teardown(t);
  });
}
