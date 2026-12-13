// 기능: 고르기 표시: 칩, 기록 정렬 메뉴
// 근거: 근거 못 찾음
// 옮기기 전: test/selection_style_aj_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AJ: 앱 전체 고르기 표시는 프라임 바탕 + 흰 글자 하나. 대표로
// 드롭다운(계획 입력 영역·노드), 메뉴(기록 정렬), 고르기 시트(목표 그래프
// 영역), 칩(계획 종류), 노드 고르기 칩에서 고른 것만 그 모양이고 체크·굵은
// 글씨가 없는지 본다.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

const _c = AppColors.light;

TextStyle _drawn(WidgetTester t, Finder text) =>
    t.renderObject<RenderParagraph>(text).text.style!;

/// 메뉴 항목 [label]의 바탕(버튼 Material 색)과 그린 글자 모양
(Color?, TextStyle) _menuItem(WidgetTester t, String label) {
  final item = find.ancestor(
    of: find.text(label).last,
    matching: find.byType(MenuItemButton),
  );
  final mat = t.widget<Material>(
    find.descendant(of: item, matching: find.byType(Material)).first,
  );
  return (mat.color, _drawn(t, find.text(label).last));
}

void _expectNoCheck() {
  expect(find.byIcon(Icons.check), findsNothing);
  expect(find.byIcon(LucideIcons.check), findsNothing);
}

void main() {
  testWidgets('칩: 고른 칩만 흰 글자, 체크 표시 없음(테마 한 곳)', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id));
    h.n.requestPlanner(PlanInputRequest(lane.id));
    await AppHarness.settle(t);
    final chips = find.byType(ChoiceChip);
    expect(chips, findsWidgets);
    final theme = Theme.of(t.element(chips.first)).chipTheme;
    expect(theme.showCheckmark, isFalse);
    expect(theme.selectedColor, _c.pri);
    var selected = 0;
    for (final e in chips.evaluate()) {
      final chip = e.widget as ChoiceChip;
      final label = (chip.label as Text).data!;
      final color = _drawn(
        t,
        find.descendant(of: find.byWidget(chip), matching: find.text(label)),
      ).color;
      if (chip.selected) {
        selected++;
        expect(color, _c.onPri, reason: label);
      } else {
        expect(color, _c.ink, reason: label);
      }
    }
    expect(selected, 1);
    await h.dispose();
  });

  testWidgets('메뉴: 기록 정렬 펼친 목록도 같은 모양', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 800));
    h.n.navigateTo(mainTab: .tracker, trackerSub: .log);
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('log_sort')));
    await AppHarness.settle(t);
    _expectNoCheck();
    expect(_menuItem(t, '최근 순').$1, _c.pri);
    expect(_menuItem(t, '최근 순').$2.color, _c.onPri);
    expect(_menuItem(t, '오래된 순').$1, isNot(_c.pri));
    await h.dispose();
  });
}
