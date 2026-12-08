// spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이
// 트리, 기간 템플릿 같은 줄 디자인)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/ui/pages/planner/views/tree_row.dart';

import 'helpers/app_harness.dart';

const _sizes = [Size(360, 780), Size(700, 1000), Size(1280, 800)];

Finder _row(String id) => find.byKey(ValueKey('timer_row_$id'));

Future<void> _tapIn(WidgetTester t, String id, IconData icon) async {
  // 트리 줄은 화면 위쪽에 있어 스크롤하지 않고 누른다(ensureVisible은 줄을
  // 목록 맨 위로 올려 앱 바 밑으로 밀어 넣는다).
  await t.tap(find.descendant(of: _row(id), matching: find.byIcon(icon)));
  await AppHarness.settle(t);
}

Future<AppHarness> _open(WidgetTester t, Size size, PlannerSubTab tab) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(tab);
  await AppHarness.settle(t);
  return h;
}

/// 루트부터 깊이 3(4단) 노드의 경로. 예시 데이터에 없으면 null.
List<TreeNode>? _deepPath(NodeTree tree) {
  for (final n in tree.nodes) {
    final a = tree.ancestors(n.id);
    if (a.length == 4 && a.every((x) => !x.hidden && !x.isExpired)) return a;
  }
  return null;
}

void main() {
  for (final size in _sizes) {
    final w = size.width.toInt();

    testWidgets('$w: 목표 그래프 옆에 늘 붙은 상세 영역이 없고, 노드를 누르면 본문 자리에 상세', (t) async {
      final h = await _open(t, size, .areas);
      expect(find.textContaining('문을 누르면 상세가 열려요'), findsNothing);
      final node = h.st.goalNodes.values.where((n) => n.layer == 1).first;
      final title = find.text(node.title);
      await t.ensureVisible(title.first);
      await t.tap(title.first);
      await AppHarness.settle(t);
      expect(find.text('그래프로 돌아가기'), findsOneWidget);
      expect(find.text('목표 그래프'), findsNothing, reason: '그래프와 나란히 두지 않음');
      await t.tap(find.text('그래프로 돌아가기'));
      await AppHarness.settle(t);
      expect(find.text('목표 그래프'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('$w: 구조 편집은 전체 깊이 트리, 중간 노드도 접고 편다', (t) async {
      final h = await _open(t, size, .areas);
      await t.tap(find.text('구조 편집').first);
      await AppHarness.settle(t);
      final path = _deepPath(h.st.tree);
      expect(path, isNotNull, reason: '예시 데이터에 4단 경로가 있어야 함');
      final [root, mid, sub, leaf] = path!;
      // 처음엔 영역만 펼침: 깊이 1까지 보임
      expect(_row(root.id), findsOneWidget);
      expect(_row(mid.id), findsOneWidget);
      expect(_row(sub.id), findsNothing);
      // 중간 노드 펼치기 → 그 아래 → 또 그 아래
      await _tapIn(t, mid.id, LucideIcons.chevronRight);
      expect(_row(sub.id), findsOneWidget);
      await _tapIn(t, sub.id, LucideIcons.chevronRight);
      expect(_row(leaf.id), findsOneWidget);
      // 들여쓰기: 깊이마다 한 단계
      final x = [
        for (final n in path)
          t
              .getTopLeft(
                find.descendant(of: _row(n.id), matching: find.text(n.name)),
              )
              .dx,
      ];
      for (var k = 1; k < 4; k++) {
        expect(x[k] - x[k - 1], closeTo(TreeRow.indent, 0.5));
      }
      // 중간 노드 접으면 하위가 모두 숨는다
      await _tapIn(t, mid.id, LucideIcons.chevronDown);
      expect(_row(sub.id), findsNothing);
      expect(_row(leaf.id), findsNothing);
      // 중간 노드에도 옮기기 메뉴
      await _tapIn(t, mid.id, LucideIcons.ellipsis);
      expect(find.text('옮기기'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('$w: 기간 템플릿은 트리와 같은 줄, 접으면 한 주가 숨는다', (t) async {
      final h = await _open(t, size, .templates);
      final tpls = h.st.templates;
      expect(tpls, isNotEmpty);
      expect(find.byType(TreeRow), findsNWidgets(tpls.length));
      final first = tpls.first;
      expect(find.text(first.periodText), findsOneWidget);
      final chevron = find.descendant(
        of: find.byKey(ValueKey('tpl_${first.id}')),
        matching: find.byIcon(LucideIcons.chevronDown),
      );
      await t.tap(chevron);
      await AppHarness.settle(t);
      expect(find.text(first.periodText), findsNothing);
      await h.dispose();
    });
  }

  testWidgets('구조 편집 끌기: 중간 노드 순서를 바꾸는 동작이 상태에 남는다', (t) async {
    final h = await _open(t, const Size(1280, 800), .areas);
    final path = _deepPath(h.st.tree)!;
    final parent = path[1].id;
    final before = [for (final k in h.st.tree.kidsOf(parent)) k.id];
    expect(before.length, greaterThan(1));
    h.n.reorderTreeKids(parent, 0, before.length);
    expect(
      [for (final k in h.st.tree.kidsOf(parent)) k.id],
      [...before.skip(1), before.first],
    );
    await h.dispose();
  });

  testWidgets('폰 가로(heightCompact): 그래프·구조 편집·템플릿 레이아웃 오류 없음', (t) async {
    final h = await _open(t, const Size(844, 390), .areas);
    expect(t.takeException(), isNull);
    await t.tap(find.text('구조 편집').first);
    await AppHarness.settle(t);
    expect(t.takeException(), isNull);
    h.n.setPlannerSubTab(.templates);
    await AppHarness.settle(t);
    expect(find.byType(TreeRow), findsWidgets);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
