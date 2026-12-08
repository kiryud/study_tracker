// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/models/plan_progress.dart';
import 'package:study_tracker/ui/widget/common/allow_wrap.dart';

import 'flutter_test_config.dart';
import 'helpers/app_harness.dart';

/// 리마인더에서 [button] 묶음(루틴·복습·투두)의 추가 화면을 연다
Future<AppHarness> _open(
  WidgetTester t,
  String button, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.reminder);
  await AppHarness.settle(t);
  final add = find.widgetWithText(TextButton, button);
  await t.ensureVisible(add);
  await AppHarness.settle(t);
  await t.tap(add);
  await AppHarness.settle(t);
  return h;
}

/// 노드 고르기 창에서 [node]까지 내려가 고른다
Future<void> _pickNode(WidgetTester t, AppState st, String nodeId) async {
  await t.tap(find.byKey(const ValueKey('reminder_node')));
  await AppHarness.settle(t);
  for (final n in st.tree.ancestors(nodeId)) {
    await t.tap(find.byKey(ValueKey('picker_kid_${n.id}')));
    await AppHarness.settle(t);
  }
  await t.tap(find.text('이 노드로'));
  await AppHarness.settle(t);
}

Future<void> _name(WidgetTester t, String name) async {
  await t.enterText(find.byType(TextField).first, name);
  await AppHarness.settle(t);
}

Future<void> _save(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('input_save')));
  await AppHarness.settle(t);
}

/// 깊이 2 이상, 줄이 있는 만료 안 된 노드
TreeNode _deep(AppState st) => st.tree.nodes.firstWhere(
  (n) =>
      st.isPickableNode(n.id) &&
      st.laneById(n.id) != null &&
      st.tree.ancestors(n.id).length >= 3,
);

void main() {
  tearDown(resetTestClock);

  group('공통 틀', () {
    testWidgets('버튼은 아래에 고정 [취소][저장], 내용만 스크롤', (t) async {
      await _open(t, '루틴');
      final bar = t.getRect(find.byKey(const ValueKey('input_buttons')));
      final cancel = t.getRect(find.byKey(const ValueKey('input_cancel')));
      final save = t.getRect(find.byKey(const ValueKey('input_save')));
      expect(cancel.left, lessThan(save.left), reason: '[취소][저장] 순서');
      // 하단 내비 바로 위(본문 맨 아래)
      final body = t.getRect(find.byType(SingleChildScrollView).last);
      expect(bar.top, greaterThanOrEqualTo(body.bottom - 1));
      expect(bar.bottom, greaterThan(844 * 0.75));
    });

    testWidgets('키보드가 올라오면 버튼은 키보드 위', (t) async {
      await _open(t, '투두');
      t.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(t.view.resetViewInsets);
      await AppHarness.settle(t);
      final bar = t.getRect(find.byKey(const ValueKey('input_buttons')));
      expect(bar.bottom, lessThanOrEqualTo(844 - 320));
      expect(t.takeException(), isNull);
    });

    testWidgets('아래 제스처 바(인셋)는 피한다', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 800));
      t.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(t.view.resetPadding);
      h.n.selectMainTab(.reminder);
      await AppHarness.settle(t);
      await t.tap(find.widgetWithText(TextButton, '루틴'));
      await AppHarness.settle(t);
      final save = t.getRect(find.byKey(const ValueKey('input_save')));
      expect(save.bottom, lessThanOrEqualTo(800 - 34));
    });

    test('어절 단위 줄바꿈: 어절 안 글자 사이에만 줄바꿈 금지 문자', () {
      expect(keepWords('돼요 수량'), '돼⁠요 수⁠량');
      expect(keepWords(' 가\n나 '), ' 가\n나 ');
      expect(keepWords('a1 b'), 'a⁠1 b');
    });

    testWidgets('설명 문장은 띄어쓰기에서만 줄이 바뀐다', (t) async {
      const text =
          '지금 등록하면 복습 간격마다 다시 알려 드려요. 내가 보고 알아볼 수 있으면 무엇이든 괜찮아요.';
      for (final w in const [120.0, 160.0, 200.0, 260.0]) {
        await t.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: w,
                child: const AllowWrap(
                  child: Text(text, style: TextStyle(fontSize: 14)),
                ),
              ),
            ),
          ),
        );
        expect(find.text(text), findsOneWidget, reason: '찾기는 원래 글자로');
        final p = t.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byType(AllowWrap),
            matching: find.byType(RichText),
          ),
        );
        // 그려진 글자 그대로 같은 폭에 다시 배치해 줄 경계를 본다
        final tp = TextPainter(
          text: p.text,
          textDirection: TextDirection.ltr,
          textScaler: p.textScaler,
        )..layout(maxWidth: p.size.width);
        addTearDown(tp.dispose);
        final plain = p.text.toPlainText();
        final metrics = tp.computeLineMetrics();
        final lines = metrics.length - 1;
        for (final m in metrics.take(lines)) {
          final start = tp
              .getPositionForOffset(Offset(1, m.baseline - m.ascent + 1))
              .offset;
          final end = tp.getLineBoundary(TextPosition(offset: start)).end;
          // 줄 끝 앞이나 다음 줄 첫 글자가 띄어쓰기
          final before = plain[end - 1];
          final after = plain[end];
          expect(
            before == ' ' || after == ' ',
            isTrue,
            reason: 'w=$w 줄 ${m.lineNumber}: "$before|$after"',
          );
        }
        expect(lines, greaterThan(0), reason: 'w=$w에서 여러 줄');
      }
    });
  });

  group('투두', () {
    testWidgets('이름만이면 기한 없는 투두, 노드는 고르면 저장', (t) async {
      final h = await _open(t, '투두');
      final node = _deep(h.st);
      await _name(t, '노드만 투두');
      await _pickNode(t, h.st, node.id);
      expect(find.text(h.st.nodePath(node.id)), findsOneWidget);
      await _save(t);
      final todo = h.st.todos.last;
      expect(todo.title, '노드만 투두');
      expect(todo.nodeId, node.id);
      expect(h.st.todoPlanOf(todo.id), isNull);
    });

    testWidgets('기한을 넣으면 노드가 있어야 저장, 저장하면 바로 플래너 계획(일시)', (t) async {
      final h = await _open(t, '투두');
      await _name(t, '기한 투두');
      await t.tap(find.byKey(const ValueKey('todo_deadline')));
      await AppHarness.settle(t);
      // 일시 고르기 창: 그대로 확인(오늘 하루 끝)
      await t.tap(find.text('확인').last);
      await AppHarness.settle(t);
      expect(
        find.byKey(const ValueKey('reminder_input_problem')),
        findsOneWidget,
      );
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('input_save')))
            .onPressed,
        isNull,
      );
      final node = _deep(h.st);
      await _pickNode(t, h.st, node.id);
      expect(find.byKey(const ValueKey('reminder_input_problem')), findsNothing);
      await _save(t);
      final todo = h.st.todos.last;
      final plan = h.st.todoPlanOf(todo.id)!;
      expect(plan.laneId, node.id);
      expect(plan.isTimed, isTrue);
      expect(plan.startMs, AppClock.nowMs());
      expect(plan.endMs, greaterThan(AppClock.nowMs()));
      expect(plan.kind, '투두');
    });
  });

  group('복습', () {
    testWidgets('간격 칩 없음, 설정 간격을 그대로, 노드는 아무 깊이', (t) async {
      final h = await _open(t, '복습');
      expect(find.byType(InputChip), findsNothing);
      expect(find.textContaining('+ '), findsNothing);
      final area = h.st.tree.roots.firstWhere((r) => !r.isExpired);
      await _name(t, '영역 복습');
      // 영역(루트)도 고를 수 있다
      await t.tap(find.byKey(const ValueKey('reminder_node')));
      await AppHarness.settle(t);
      await t.tap(find.byKey(ValueKey('picker_kid_${area.id}')));
      await AppHarness.settle(t);
      await t.tap(find.text('이 노드로'));
      await AppHarness.settle(t);
      await _save(t);
      final r = h.st.reviews.last;
      expect(r.laneId, area.id);
      expect(r.customIntervals, isNull, reason: '항목마다 간격을 두지 않음');
      expect(r.dueDay, h.st.todayIndex + h.st.reviewIntervals.first);
    });
  });

  group('루틴', () {
    testWidgets('수량 목표: 라벨은 짧게, 비우면 단위 막힘, 넣으면 단위 기본값', (t) async {
      final h = await _open(t, '루틴');
      expect(find.text('수량 목표'), findsOneWidget);
      TextField unit() =>
          t.widget<TextField>(find.byKey(const ValueKey('routine_unit')));
      expect(unit().enabled, isFalse);
      expect(unit().controller!.text, '');
      await t.enterText(find.byKey(const ValueKey('routine_goal')), '30');
      await AppHarness.settle(t);
      expect(unit().enabled, isTrue);
      expect(unit().controller!.text, '개');
      // 폰은 두 칸을 위아래로
      final g = t.getRect(find.byKey(const ValueKey('routine_goal')));
      final u = t.getRect(find.byKey(const ValueKey('routine_unit')));
      expect(u.top, greaterThan(g.bottom));
      await _name(t, '수량 루틴');
      await _save(t);
      final r = h.st.routines.last;
      expect(r.qtyGoal, 30);
      expect(r.qtyUnit, '개');
    });

    testWidgets('수량을 비우면 단위는 저장하지 않음', (t) async {
      final h = await _open(t, '루틴');
      await _name(t, '수량 없는 루틴');
      await _save(t);
      final r = h.st.routines.last;
      expect(r.qtyGoal, isNull);
      expect(r.qtyUnit, isNull);
    });

    testWidgets('넓은 창은 수량·단위가 나란히', (t) async {
      await _open(t, '루틴', size: const Size(840, 1000));
      final g = t.getRect(find.byKey(const ValueKey('routine_goal')));
      final u = t.getRect(find.byKey(const ValueKey('routine_unit')));
      expect(u.left, greaterThan(g.right));
      expect(u.top, g.top);
    });

    testWidgets('요일 7칸은 좁은 폰에서도 한 줄에 모두, 폭이 같음', (t) async {
      await _open(t, '루틴', size: const Size(320, 700));
      final rects = [
        for (var d = 0; d < 7; d++)
          t.getRect(find.byKey(ValueKey('routine_day_$d'))),
      ];
      for (final r in rects) {
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(320));
        expect(r.width, closeTo(rects.first.width, 0.5));
      }
    });

    testWidgets('요일: 프리셋은 요일을 한 번에, 직접 바꾸면 프리셋 선택이 풀림', (t) async {
      final h = await _open(t, '루틴');
      bool chip(String key) =>
          t.widget<ChoiceChip>(find.byKey(ValueKey(key))).selected;
      bool day(int d) =>
          t.widget<FilterChip>(find.byKey(ValueKey('routine_day_$d'))).selected;
      expect(chip('routine_preset_매일'), isTrue);
      await t.tap(find.byKey(const ValueKey('routine_preset_평일')));
      await AppHarness.settle(t);
      expect([for (var d = 0; d < 7; d++) day(d)], [
        true,
        true,
        true,
        true,
        true,
        false,
        false,
      ]);
      expect(chip('routine_preset_평일'), isTrue);
      // 요일 칩은 주 시작 요일부터
      final first = t
          .getRect(find.byKey(ValueKey('routine_day_${h.st.weekStartDay}')))
          .left;
      for (var d = 0; d < 7; d++) {
        expect(
          t.getRect(find.byKey(ValueKey('routine_day_$d'))).left,
          greaterThanOrEqualTo(first),
        );
      }
      final sat = find.byKey(const ValueKey('routine_day_5'));
      await t.ensureVisible(sat);
      await AppHarness.settle(t);
      await t.tap(sat);
      await AppHarness.settle(t);
      expect(chip('routine_preset_평일'), isFalse);
      expect(chip('routine_preset_매일'), isFalse);
      await _name(t, '평일+토 루틴');
      await _save(t);
      expect(h.st.routines.last.weekdays, {0, 1, 2, 3, 4, 5});
    });

    testWidgets('연결할 노드', (t) async {
      final h = await _open(t, '루틴');
      final node = _deep(h.st);
      await _name(t, '노드 루틴');
      await _pickNode(t, h.st, node.id);
      await _save(t);
      expect(h.st.routines.last.nodeId, node.id);
    });
  });
}
