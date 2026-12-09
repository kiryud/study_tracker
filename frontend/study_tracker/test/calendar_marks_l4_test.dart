// issues_1208 L-4 → issues_1208b AT-2: 템플릿 탭에서 날짜 항목·D-day를 넣고
// 고치고 지운다. 플래너 디자인 설정에는 더 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_marks.dart';
import 'package:study_tracker/ui/pages/planner/calendar_marks_editor.dart';

import 'helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.templates);
  await AppHarness.settle(t);
  return h;
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  final list = find
      .descendant(
        of: find.byKey(const ValueKey('templates_list')),
        matching: find.byType(Scrollable),
      )
      .first;
  if (f.evaluate().isEmpty && list.evaluate().isNotEmpty) {
    await t.scrollUntilVisible(f, 200, scrollable: list.first);
  }
  await Scrollable.ensureVisible(t.element(f), alignment: 0.5);
  await AppHarness.settle(t);
  // 추가 줄은 왼쪽 버튼을 누른다
  final btn = find.descendant(of: f, matching: find.byType(TextButton));
  await t.tap(btn.evaluate().isEmpty ? f : btn);
  await AppHarness.settle(t);
}

Future<void> _name(WidgetTester t, String key, String text) async {
  await t.enterText(find.byKey(ValueKey(key)), text);
  await AppHarness.settle(t);
}

void main() {
  // 같은 기능(추가)은 세 구역 모두 같은 모양·같은 자리
  for (final size in const [Size(320, 640), Size(840, 900), Size(1280, 900)]) {
    testWidgets('세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 (${size.width})', (t) async {
      final h = await _open(t, size: size);
      expect(find.byType(FloatingActionButton), findsNothing);
      final rects = <Rect>[];
      for (final key in ['tpl_add', 'item_add', 'dday_add']) {
        final f = find.byKey(ValueKey(key));
        await t.scrollUntilVisible(
          f,
          200,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('templates_list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await AppHarness.settle(t);
        expect(t.widget(f), isA<CalendarMarkAddButton>());
        rects.add(
          t.getRect(find.descendant(of: f, matching: find.byType(TextButton))),
        );
      }
      for (final r in rects.skip(1)) {
        expect(r.left, closeTo(rects.first.left, 0.5));
        expect(r.height, closeTo(rects.first.height, 0.5));
      }
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

  testWidgets('탭 이름은 템플릿, 플래너 디자인 설정에는 D-day·반복 일정이 없다', (t) async {
    final h = await _open(t);
    expect(find.text('템플릿'), findsWidgets);
    expect(find.byKey(const ValueKey('item_add')), findsOneWidget);
    appRouter.go(AppPage.plannerDesign.path);
    await AppHarness.settle(t);
    expect(find.text('반복 일정'), findsNothing);
    expect(find.text('D-day 추가'), findsNothing);
    await h.dispose();
  });

  testWidgets('D-day: 기본은 남은 날, 지난 날·둘 다로 바꿀 수 있다', (t) async {
    final h = await _open(t);
    final today = h.st.todayIndex;
    await _tap(t, 'dday_add');
    await _name(t, 'dday_name', '시험');
    final save = find.byKey(const ValueKey('dday_save'));
    // D-day 창에는 간격 칸이 없다(간격은 날짜 항목의 n일마다 반복)
    expect(find.byKey(const ValueKey('dday_step')), findsNothing);
    expect(find.textContaining('간격'), findsNothing);
    await t.tap(save);
    await AppHarness.settle(t);
    final d = h.st.ddays.single;
    expect((d.baseDay, d.count), (today, DDayCount.before));
    expect(h.st.marksOn(today - 3), ['D-3 시험'], reason: '날마다 센다');
    expect(h.st.marksOn(today - 7), ['D-7 시험']);
    expect(h.st.marksOn(today + 7), isEmpty);
    await _tap(t, 'dday_row_${d.id}');
    await t.tap(find.byKey(const ValueKey('dday_count_after')));
    await AppHarness.settle(t);
    await t.tap(save);
    await AppHarness.settle(t);
    expect(h.st.marksOn(today + 7), ['D+7 시험']);
    expect(h.st.marksOn(today - 7), isEmpty);
    await _tap(t, 'dday_row_${d.id}');
    await t.tap(find.byKey(const ValueKey('dday_count_both')));
    await AppHarness.settle(t);
    await t.tap(save);
    await AppHarness.settle(t);
    expect(h.st.marksOn(today - 7), ['D-7 시험']);
    expect(h.st.marksOn(today + 7), ['D+7 시험']);
    await h.dispose();
  });

  testWidgets('날짜 항목 n일마다: 기준일부터 간격(일)마다, 숫자만 받는다', (t) async {
    final h = await _open(t);
    final today = h.st.todayIndex;
    await _tap(t, 'item_add');
    await _name(t, 'item_name', '만난 날');
    await t.tap(find.byKey(const ValueKey('item_repeat')));
    await AppHarness.settle(t);
    await t.tap(find.text('n일마다').last);
    await AppHarness.settle(t);
    final save = find.byKey(const ValueKey('item_save'));
    // 간격을 적기 전에는 저장할 수 없다
    expect(t.widget<FilledButton>(save).onPressed, isNull);
    expect(find.byKey(const ValueKey('item_base')), findsOneWidget);
    expect(find.byKey(const ValueKey('item_day')), findsNothing);
    // 숫자가 아닌 글자는 들어가지 않는다
    await _name(t, 'item_step_days', 'ㅇ');
    expect(
      t
          .widget<TextField>(find.byKey(const ValueKey('item_step_days')))
          .controller!
          .text,
      isEmpty,
    );
    await _name(t, 'item_step_days', '100');
    await t.tap(save);
    await AppHarness.settle(t);
    final e = h.st.dateItems.single;
    expect(e.when, EveryNDays(baseDay: today, stepDays: 100));
    expect(h.st.dateItemsOn(today), [e]);
    expect(h.st.dateItemsOn(today + 100), [e]);
    expect(h.st.dateItemsOn(today + 200), [e]);
    expect(h.st.dateItemsOn(today + 99), isEmpty);
    expect(h.st.dateItemsOn(today - 100), isEmpty, reason: '기준일 전에는 없다');
    // 다시 열면 같은 값이 보인다
    await _tap(t, 'item_row_${e.id}');
    expect(find.text('n일마다'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('날짜 항목: 하루(색 자동) → 기간 → 반복 → 시각, 지우기는 확인 뒤', (t) async {
    final h = await _open(t);
    final today = h.st.todayIndex;
    // 하루: 기본은 반복 안 함, 오늘 하루, 색은 자동
    await _tap(t, 'item_add');
    await _name(t, 'item_name', '가족 기념일');
    await t.tap(find.byKey(const ValueKey('item_save')));
    await AppHarness.settle(t);
    final a = h.st.dateItems.single;
    expect(a.when, OnceDays(today, today));
    expect(a.colorHex, isNotEmpty);
    expect(h.st.dateItemsOn(today), [a]);
    // 두 번째 항목은 자동 색이 다르다
    await _tap(t, 'item_add');
    await _name(t, 'item_name', '축제');
    await t.tap(find.byKey(const ValueKey('item_save')));
    await AppHarness.settle(t);
    expect(h.st.dateItems[1].colorHex, isNot(a.colorHex));

    // 기간: 끝일을 사흘 뒤로(고르기 창 대신 상태로 확인하기 위해 고쳐 저장)
    h.n.saveDateItem(
      h.st.dateItems[1].copyWith(when: OnceDays(today, today + 2)),
    );
    await AppHarness.settle(t);
    expect(h.st.dateItemsOn(today + 2).map((e) => e.name), ['축제']);
    expect(h.st.dateItemsOn(today + 3), isEmpty);

    // 반복: 매년(오늘의 월·일), 기간 2일
    await _tap(t, 'item_row_${a.id}');
    await t.tap(find.byKey(const ValueKey('item_repeat')));
    await AppHarness.settle(t);
    await t.tap(find.text('매년').last);
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('item_span')));
    await AppHarness.settle(t);
    await t.tap(find.text('2일').last);
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('item_save')));
    await AppHarness.settle(t);
    final date = StudyDateUtils.dateFromDayIndex(today);
    expect(
      h.st.dateItems.first.when,
      Repeating(
        RepeatRule(repeat: .yearly, monthList: [date.month], day: date.day),
        2,
      ),
    );
    expect(h.st.dateItems.first.colorHex, a.colorHex);

    // 시각은 없다(issues_1208b AZ-3): 반복 안 함이면 시작일·끝일만
    await _tap(t, 'item_add');
    await _name(t, 'item_name', '면접');
    expect(find.byKey(const ValueKey('item_timed')), findsNothing);
    expect(find.byKey(const ValueKey('item_start')), findsOneWidget);
    expect(find.byKey(const ValueKey('item_end')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('item_save')));
    await AppHarness.settle(t);
    expect(h.st.dateItems.last.when, OnceDays(today, today));

    // 지우기
    final last = h.st.dateItems.last;
    await _tap(t, 'item_row_${last.id}');
    await t.tap(find.byKey(const ValueKey('item_delete')));
    await AppHarness.settle(t);
    expect(h.st.dateItems, hasLength(3)); // 아직 확인 전
    await t.tap(find.byKey(const ValueKey('mark_delete_confirm')));
    await AppHarness.settle(t);
    expect(h.st.dateItems, hasLength(2));

    final h2 = await h.relaunch();
    expect(h2.st.dateItems.map((e) => e.name), ['가족 기념일', '축제']);
    expect(t.takeException(), isNull);
    await h2.dispose();
  });

  testWidgets('색을 고르면 그 색', (t) async {
    final h = await _open(t, size: const Size(390, 844));
    await _tap(t, 'item_add');
    await _name(t, 'item_name', '이벤트');
    await t.tap(find.byKey(const ValueKey('item_color_4')));
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('item_save')));
    await AppHarness.settle(t);
    expect(h.st.dateItems.single.colorHex, '#00897B');
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
