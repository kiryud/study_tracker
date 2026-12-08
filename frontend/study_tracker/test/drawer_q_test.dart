// issues_1208 Q: ☰ 전체 메뉴의 줄 모양을 좌측 내비와 같게(같은 줄 위젯)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/widget/common/nav_drawer_rows.dart';

import 'helpers/app_harness.dart';

final _side = find.byKey(const ValueKey('side_nav'));
final _end = find.byKey(const ValueKey('end_drawer'));

Future<AppHarness> _open(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
  // 좌측 내비가 레일(접힘)이면 펼쳐 두고 비교한다
  final compact = size.height < 480;
  if (compact ? h.st.railCollapsedCompact : h.st.railCollapsed) {
    h.n.toggleRailCollapsed(compact: compact);
  }
  await AppHarness.settle(t);
  await t.tap(find.byTooltip('전체 메뉴'));
  await AppHarness.settle(t);
  return h;
}

Finder _in(Finder drawer, Finder f) => find.descendant(of: drawer, matching: f);

/// 서랍 왼쪽에서 잰 줄의 모양: 줄 높이, 아이콘·글자 시작, 선택 배경 색
({double h, double icon, double text, Color? fill}) _rowShape(
  WidgetTester t,
  Finder drawer,
  String label,
) {
  final left = t.getRect(drawer).left;
  final row = _in(
    drawer,
    find.byWidgetPredicate((w) => w is NavDrawerRow && w.label == label),
  );
  final text = _in(row, find.text(label));
  final icon = _in(row, find.byType(Icon)).first;
  final box =
      t
              .widget<Container>(
                find.ancestor(of: text, matching: find.byType(Container)).first,
              )
              .decoration
          as BoxDecoration?;
  return (
    h: t.getSize(row).height,
    icon: t.getRect(icon).left - left,
    text: t.getRect(text).left - left,
    fill: box?.color,
  );
}

({double h, double text, Color? fill}) _subShape(
  WidgetTester t,
  Finder drawer,
  String label,
) {
  final left = t.getRect(drawer).left;
  final row = _in(
    drawer,
    find.byWidgetPredicate((w) => w is NavDrawerSubRow && w.label == label),
  );
  return (
    h: t.getSize(row).height,
    text: t.getRect(_in(row, find.text(label))).left - left,
    fill: t
        .widget<Material>(_in(row, find.byKey(ValueKey('sub_row_pill_$label'))))
        .color,
  );
}

void main() {
  // 좌측 내비가 펼쳐져 있는 창: 두 서랍을 나란히 비교
  for (final size in const [
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
    Size(844, 390),
  ]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}: '
        '큰 항목·하위 항목 줄이 좌측 내비와 같은 모양', (t) async {
      final h = await _open(t, size);
      expect(_side, findsOneWidget);
      expect(_end, findsOneWidget);
      bool shown(Finder drawer, String l) =>
          _in(drawer, find.text(l)).evaluate().isNotEmpty;
      // 낮은 창에서는 목록이 보이는 줄만 만든다: 두 서랍에 다 있는 줄만 비교
      final tabs = [
        for (final tab in MainNavTab.values)
          if (shown(_side, tab.label) && shown(_end, tab.label)) tab,
      ];
      final subs = [
        for (final l in [
          for (final v in TrackerSubTab.values) v.label,
          for (final v in PlannerSubTab.values) v.label,
        ])
          if (shown(_side, l) && shown(_end, l)) l,
      ];
      expect(tabs, isNotEmpty);
      expect(subs, isNotEmpty);
      for (final tab in tabs) {
        expect(
          _rowShape(t, _end, tab.label),
          _rowShape(t, _side, tab.label),
          reason: tab.label,
        );
      }
      for (final l in subs) {
        expect(_subShape(t, _end, l), _subShape(t, _side, l), reason: l);
      }
      // 같은 펼치기 표시
      expect(
        _in(
          _end,
          find.byKey(ValueKey('nav_expand_${MainNavTab.planner.label}')),
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

  for (final size in const [Size(320, 640), Size(600, 900)]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('${size.width.toInt()} 배율 $scale: 전체 메뉴는 같은 줄 위젯, '
          '펼치기 표시로 하위 항목을 접고 편다', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _open(t, size);
        final areas = PlannerSubTab.areas.label;
        final s = _subShape(t, _end, areas);
        expect(s.h, NavDrawerSubRow.height);
        expect(s.fill, isNot(Colors.transparent), reason: '지금 화면 선택 표시');
        final r = _rowShape(t, _end, MainNavTab.planner.label);
        expect(r.h, NavDrawerRow.height);
        expect(r.fill, isNot(Colors.transparent));
        final subRow = find.byWidgetPredicate(
          (w) => w is NavDrawerSubRow && w.label == areas,
        );
        await t.tap(
          _in(
            _end,
            find.byKey(ValueKey('nav_expand_${MainNavTab.planner.label}')),
          ),
        );
        await AppHarness.settle(t);
        expect(_in(_end, subRow), findsNothing);
        await t.tap(
          _in(
            _end,
            find.byKey(ValueKey('nav_expand_${MainNavTab.planner.label}')),
          ),
        );
        await AppHarness.settle(t);
        expect(_in(_end, subRow), findsOneWidget);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
