// 뼈대 설계 '기간 템플릿 관리와 캘린더 표시': 연은 달 이름 아래 이름표, 월은 날짜
// 칸 위쪽 띠(시작 칸과 주의 첫 칸에만 이름), ∞는 특이사항 열 안 세로 선, 주·일은
// "수업 · 2학기"처럼 이름이 붙은 블록.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/models/occupancy.dart';

import 'helpers/app_harness.dart';

const _sizes = [Size(320, 640), Size(600, 900), Size(840, 1000), Size(1280, 800)];

Future<AppHarness> _open(WidgetTester t, Size size, CalendarViewMode mode) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(mode);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final size in _sizes) {
    final w = size.width.toInt();
    for (final scale in const [1.0, 1.3]) {
      testWidgets('$w 배율 $scale: 월 보기 띠', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _open(t, size, .month);
        final today = h.st.todayIndex;
        final on = h.st.templatesIn(today, today);
        expect(on, isNotEmpty, reason: '예시 데이터에 오늘 걸친 템플릿이 있다');
        for (final tpl in on) {
          expect(find.byKey(ValueKey('month_tpl_${tpl.id}_$today')), findsOneWidget);
        }
        // 이달에 시작하는 템플릿: 시작 전날 칸에는 띠가 없고 시작 칸에 이름
        final month0 = h.st.weekStartOf(today - 7);
        final starts = h.st.templates.where((x) => x.startDay > month0 && x.startDay > today);
        for (final tpl in starts.take(1)) {
          final cell = find.byKey(ValueKey('month_tpl_${tpl.id}_${tpl.startDay}'));
          if (cell.evaluate().isEmpty) continue;
          expect(find.byKey(ValueKey('month_tpl_${tpl.id}_${tpl.startDay - 1}')), findsNothing);
          expect(find.descendant(of: cell, matching: find.text(tpl.name)), findsOneWidget);
        }
        // 이름은 시작 칸·주의 첫 칸에만: 주 가운데 칸에는 없다
        final tpl = on.first;
        final mid = h.st.weekStartOf(today) + 3;
        if (mid != tpl.startDay && tpl.startDay <= mid && mid <= tpl.endDay) {
          expect(
            find.descendant(
              of: find.byKey(ValueKey('month_tpl_${tpl.id}_$mid')),
              matching: find.text(tpl.name),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byKey(ValueKey('month_tpl_${tpl.id}_${h.st.weekStartOf(today)}')),
              matching: find.text(tpl.name),
            ),
            findsOneWidget,
          );
        }
        expect(t.takeException(), isNull);
        await h.dispose();
      });

      testWidgets('$w 배율 $scale: 연 보기 이름표', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _open(t, size, .year);
        // 1월 줄은 있고(그해에 템플릿이 있으면 열두 달 같은 높이), 이름표는 걸친 달에만
        final jan = find.byKey(const ValueKey('year_tpl_1'));
        expect(jan, findsOneWidget);
        final t1 = h.st.templates.first;
        expect(find.descendant(of: jan, matching: find.text(t1.name)), findsNothing);
        expect(t.takeException(), isNull);
        await h.dispose();
      });

      testWidgets('$w 배율 $scale: ∞ 보기 세로 선, 주 보기 블록 이름', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _open(t, size, .infinite);
        final today = h.st.todayIndex;
        final ws = h.st.weekStartOf(today);
        for (final tpl in h.st.templatesIn(ws, ws + 6)) {
          expect(find.byKey(ValueKey('inf_tpl_${tpl.id}_$ws')), findsOneWidget);
        }
        expect(t.takeException(), isNull);

        h.n.setCalendarViewMode(.week);
        await AppHarness.settle(t);
        final slots = [for (var d = ws; d < ws + 7; d++) ...h.st.occupiedOn(d)];
        expect(slots, isNotEmpty);
        final s = slots.first;
        expect(find.text('${s.title} · ${s.template}'), findsWidgets);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }

  testWidgets('템플릿이 없으면 띠·이름표·선이 없다', (t) async {
    final h = await AppHarness.launch(
      t,
      size: const Size(390, 844),
      overrides: [
        ...AppHarness.offlineServer,
        appSeedLoaderProvider.overrideWithValue(() async => <String, dynamic>{}),
      ],
    );
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.month);
    await AppHarness.settle(t);
    expect(
      find.byWidgetPredicate((w) => '${w.key}'.contains('month_tpl_')),
      findsNothing,
    );
    h.n.setCalendarViewMode(.year);
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('year_tpl_1')), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
