// 기능: 전체 메뉴 하위 항목: 지금 화면은 프라임 배경 + 흰 글자
// 근거: CLAUDE.md:50
// 옮기기 전: test/audit_stage6_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 6단계: CLAUDE.md 규칙 위반(하드코딩 등) 재현 테스트
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('전체 메뉴의 하위 항목: 지금 화면은 프라임 배경 + 흰 글자', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 800));
    h.n.navigateTo(mainTab: .planner, plannerSub: PlannerSubTab.values.last);
    await AppHarness.settle(t);
    await t.tap(find.byTooltip('전체 메뉴'));
    await AppHarness.settle(t);
    final c = t.element(find.byType(Scaffold).first).colors;
    final sel = PlannerSubTab.values.last.label;
    final other = PlannerSubTab.values.first.label;
    Text textOf(String l) => t.widget<Text>(find.text(l).last);
    // 좌측 내비와 같은 하위 줄(issues_1208 Q): 선택 표시는 글자를 감싼 알약
    Color? boxOf(String l) =>
        t.widget<Material>(find.byKey(ValueKey('sub_row_pill_$l')).last).color;
    expect(textOf(sel).style?.color, c.onPri);
    expect(boxOf(sel), c.pri);
    expect(textOf(other).style?.color, isNot(c.onPri));
    expect(boxOf(other), isNot(c.pri));
    await h.dispose();
  });
}
