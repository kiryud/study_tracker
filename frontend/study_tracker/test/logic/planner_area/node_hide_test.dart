// 기능: 노드 숨기기·숨김 풀기
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:122, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:392
// 옮기기 전: test/node_hide_test.dart
//
// 옮기기 전 머리말:
// 뼈대 설계 "숨기기: ⋯ 메뉴에서 숨긴다. 지운 것이 아니라 고르기 목록과 보기에서만
// 빠진다." 구조 편집에서 숨기고, 숨긴 줄에서 다시 푼다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';

import '../../helpers/app_harness.dart';

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 1000),
  Size(1280, 800),
];

void main() {
  for (final size in _sizes) {
    final w = size.width.toInt();
    for (final scale in const [1.0, 1.3]) {
      testWidgets('$w 배율 $scale: ⋯ 숨기기 → 숨김 줄 → 숨김 풀기', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await AppHarness.launch(
          t,
          size: size,
          overrides: [
            ...AppHarness.offlineServer,
            appSeedLoaderProvider.overrideWithValue(
              () async => <String, dynamic>{},
            ),
          ],
        );
        h.n.selectMainTab(.planner);
        h.n.setPlannerSubTab(.areas);
        await AppHarness.settle(t);
        final area = h.n.addNode(name: '아주 긴 이름을 가진 영역 하나 둘 셋 넷 다섯');
        final kid = h.n.addNode(parentId: area, name: '하위 노드 이름도 길게 길게 길게 길게');
        await AppHarness.settle(t);

        // 하위 하나뿐인 것을 숨긴다: 줄은 '숨김'으로 남고 고르기에서 빠진다
        await t.tap(find.byKey(ValueKey('tree_more_$kid')));
        await AppHarness.settle(t);
        await t.tap(find.byKey(const ValueKey('tree_menu_hide')));
        await AppHarness.settle(t);
        expect(h.st.tree.nodeOf(kid)!.hidden, isTrue);
        expect(h.st.isPickableNode(kid), isFalse);
        expect(find.byKey(ValueKey('tree_hidden_$kid')), findsOneWidget);
        expect(find.text('숨김'), findsOneWidget);
        expect(t.takeException(), isNull);

        // 숨긴 줄의 ⋯에서 푼다
        await t.tap(find.byKey(ValueKey('tree_more_$kid')));
        await AppHarness.settle(t);
        expect(find.byKey(const ValueKey('tree_menu_hide')), findsNothing);
        await t.tap(find.byKey(const ValueKey('tree_menu_unhide')));
        await AppHarness.settle(t);
        expect(h.st.tree.nodeOf(kid)!.hidden, isFalse);
        expect(h.st.isPickableNode(kid), isTrue);
        expect(find.byKey(ValueKey('tree_hidden_$kid')), findsNothing);

        // 영역을 숨겨도 구조 편집에는 남아 풀 수 있다
        h.n.setNodeHidden(area, true);
        await AppHarness.settle(t);
        expect(find.byKey(ValueKey('tree_hidden_$area')), findsOneWidget);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
