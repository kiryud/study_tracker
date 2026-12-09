// issues_1208b BH: 회색 그림자 없애기. 상자 선 밖으로 번지는 그림자(Material elevation,
// BoxDecoration.boxShadow)가 화면에 없어야 한다. 남기는 것: 시험 화면 지금 과목 점
// 둘레 번짐, 포모도로 원판 아우라(이 테스트는 그 화면을 보지 않는다).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/ui/widget/common/action_sheet.dart';
import 'package:study_tracker/ui/widget/common/coachmark.dart';

import 'helpers/app_harness.dart';

const _sizes = [
  Size(320, 760),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
];

/// 지금 그려진 것 중 그림자를 가진 것
List<String> _shadows(WidgetTester t) {
  final found = <String>[];
  for (final e in find.byType(Material).evaluate()) {
    final m = e.widget as Material;
    if (m.elevation > 0) {
      found.add('Material(${m.key}) elevation ${m.elevation}');
    }
  }
  for (final e in find.byType(Container).evaluate()) {
    final d = (e.widget as Container).decoration;
    if (d is BoxDecoration && (d.boxShadow?.isNotEmpty ?? false)) {
      found.add('Container(${e.widget.key}) boxShadow');
    }
  }
  for (final e in find.byType(DecoratedBox).evaluate()) {
    final d = (e.widget as DecoratedBox).decoration;
    if (d is BoxDecoration && (d.boxShadow?.isNotEmpty ?? false)) {
      found.add('DecoratedBox(${e.widget.key}) boxShadow');
    }
  }
  return found;
}

Future<AppHarness> _launch(WidgetTester t, Size size, double s) {
  t.platformDispatcher.textScaleFactorTestValue = s;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  return AppHarness.launch(t, size: size);
}

void main() {
  test('테마: 떠 있는 버튼·대화상자·메뉴·시트·스낵바·카드 그림자 0', () {
    for (final th in [AppTheme.light, AppTheme.dark]) {
      final fab = th.floatingActionButtonTheme;
      expect([
        fab.elevation,
        fab.focusElevation,
        fab.hoverElevation,
        fab.highlightElevation,
        fab.disabledElevation,
      ], everyElement(0));
      expect(th.dialogTheme.elevation, 0);
      expect(th.dialogTheme.shadowColor, Colors.transparent);
      expect(th.dialogTheme.surfaceTintColor, Colors.transparent);
      expect(th.popupMenuTheme.elevation, 0);
      expect(th.popupMenuTheme.shadowColor, Colors.transparent);
      expect(th.menuTheme.style!.elevation!.resolve({}), 0);
      expect(th.menuTheme.style!.shadowColor!.resolve({}), Colors.transparent);
      expect(th.dropdownMenuTheme.menuStyle!.elevation!.resolve({}), 0);
      expect(th.bottomSheetTheme.elevation, 0);
      expect(th.bottomSheetTheme.modalElevation, 0);
      expect(th.bottomSheetTheme.shadowColor, Colors.transparent);
      expect(th.snackBarTheme.elevation, 0);
      expect(th.cardTheme.elevation, 0);
      expect(th.cardTheme.shadowColor, Colors.transparent);
      expect(th.cardTheme.surfaceTintColor, Colors.transparent);
    }
  });

  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()} s=$s';

      testWidgets('전체 메뉴 서랍: 그림자 없음, 뒤 어두운 막은 그대로 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        await t.tap(find.byTooltip('전체 메뉴'));
        await AppHarness.settle(t);
        final drawer = find.byKey(const ValueKey('end_drawer'));
        expect(drawer, findsOneWidget);
        expect(_shadows(t), isEmpty);
        expect(t.takeException(), isNull);
        await h.dispose();
      });

      testWidgets('∞ 보기: 노란 점 번짐·고른 칸 고리 그림자 없음, 고리는 테두리 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
        h.n.setCalendarViewMode(.infinite);
        await AppHarness.settle(t);
        final lane = h.st.lanes.first.id;
        final dot = find.byKey(ValueKey('inf_leaf_dot_$lane'));
        final before = t.getRect(dot);
        h.n.tapInfiniteHeaderCell('L:$lane');
        await AppHarness.settle(t);
        // 칸 크기·자리는 그대로
        expect(t.getRect(dot), before);
        final ring = t
            .widgetList<Container>(
              find.descendant(of: dot, matching: find.byType(Container)),
            )
            .map((w) => w.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((d) => d.shape == BoxShape.circle);
        final side = (ring.border! as Border).top;
        expect(side.width, 2.5);
        expect(side.strokeAlign, BorderSide.strokeAlignOutside);
        expect(ring.boxShadow, isNull);
        expect(_shadows(t), isEmpty);
        expect(t.takeException(), isNull);
        await h.dispose();
      });

      testWidgets('연·월 작은 창: elevation 0 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
        h.n.setCalendarViewMode(.month);
        await AppHarness.settle(t);
        final cell = find.byKey(ValueKey('month_day_${h.st.todayIndex}'));
        await t.ensureVisible(cell);
        await AppHarness.settle(t);
        await t.tapAt(t.getTopLeft(cell) + const Offset(6, 6));
        await AppHarness.settle(t);
        expect(find.byKey(const ValueKey('day_peek')), findsOneWidget);
        expect(_shadows(t), isEmpty);
        await h.dispose();
      });

      testWidgets('대화상자·아래 시트·고르기 메뉴·스낵바: 그림자 없음 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        final ctx = t.element(find.byType(Scaffold).first);
        // 대화상자
        showDialog<void>(
          context: ctx,
          builder: (_) => const AlertDialog(title: Text('확인')),
        );
        await AppHarness.settle(t);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(_shadows(t), isEmpty);
        Navigator.of(ctx).pop();
        await AppHarness.settle(t);
        // 아래 시트
        showActionSheet<void>(
          ctx,
          builder: (_) =>
              const ActionSheet(title: '시트', actions: [], children: []),
        );
        await AppHarness.settle(t);
        expect(_shadows(t), isEmpty);
        Navigator.of(ctx).pop();
        await AppHarness.settle(t);
        // 스낵바
        ctx.showAppSnackBar('저장했어요.');
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(SnackBar), findsOneWidget);
        expect(_shadows(t), isEmpty);
        // 고르기 메뉴(MenuAnchor: 플래너 보기 고르기)
        ScaffoldMessenger.of(ctx).clearSnackBars();
        h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
        await AppHarness.settle(t);
        await t.tap(find.byKey(const ValueKey('planner_view_button')));
        await AppHarness.settle(t);
        expect(find.byType(MenuItemButton), findsWidgets);
        expect(_shadows(t), isEmpty);
        await h.dispose();
      });

      testWidgets('떠 있는 버튼(템플릿 추가): 그림자 없음 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        h.n.navigateTo(mainTab: .planner, plannerSub: .templates);
        await AppHarness.settle(t);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(_shadows(t), isEmpty);
        await h.dispose();
      });
    }
  }

  testWidgets('처음 사용 안내 말풍선: elevation 0', (t) async {
    CoachmarkAutoStart.enabled = true;
    addTearDown(() => CoachmarkAutoStart.enabled = false);
    final h = await AppHarness.launch(t, overrides: AppHarness.offlineServer);
    h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
    h.n.setCalendarViewMode(.infinite);
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('coach_overlay')), findsOneWidget);
    expect(_shadows(t), isEmpty);
    await h.dispose();
  });
}
