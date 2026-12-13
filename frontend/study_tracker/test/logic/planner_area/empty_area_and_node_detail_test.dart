// 기능: 영역 관리: 그래프 없는 영역, 노드 상세
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:389, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:393
// 옮기기 전: test/area_node_detail_test.dart
//
// 옮기기 전 머리말:
// 뼈대 설계 '영역 관리의 조작': 그래프가 없는 영역은 하위 목록과 "구조 편집에서
// 노드 만들기", 노드 이름을 누르면 노드 상세(데이터가 없는 노드도 열린다).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/pages/planner/views/node_period_card.dart';

import '../../helpers/app_harness.dart';

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 1000),
  Size(1280, 800),
];

Future<AppHarness> _openEmpty(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(
    t,
    size: size,
    overrides: [
      ...AppHarness.offlineServer,
      appSeedLoaderProvider.overrideWithValue(() async => <String, dynamic>{}),
    ],
  );
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.areas);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final size in _sizes) {
    final w = size.width.toInt();
    for (final scale in const [1.0, 1.3]) {
      testWidgets('$w 배율 $scale: 영역이 없으면 구조 편집이 먼저, 만든 노드는 이름을 눌러 상세', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _openEmpty(t, size);
        expect(find.byKey(const ValueKey('tree_add_area')), findsOneWidget);

        final area = h.n.addNode(name: '아주 긴 이름을 가진 영역 하나 둘 셋 넷 다섯');
        final kid = h.n.addNode(parentId: area, name: '하위 노드 이름도 길게 길게 길게 길게');
        await AppHarness.settle(t);

        // 목표 그래프 탭: 그래프가 없으니 하위 목록과 구조 편집으로 가는 버튼
        await t.tap(find.text('목표 그래프'));
        await AppHarness.settle(t);
        expect(find.byKey(const ValueKey('graph_no_nodes')), findsOneWidget);
        expect(find.text('구조 편집에서 노드 만들기'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.tap(find.byKey(const ValueKey('graph_to_tree')));
        await AppHarness.settle(t);

        // 구조 편집: 이름을 누르면 상세(기간 카드, 진도·목표 빈칸, 하위)
        await t.tap(find.text(h.st.tree.nodeOf(area)!.name).first);
        await AppHarness.settle(t);
        expect(find.byKey(const ValueKey('tree_node_detail')), findsOneWidget);
        expect(find.byType(NodePeriodCard), findsOneWidget);
        expect(find.text('아직 목표가 없어요.'), findsOneWidget);
        expect(find.text('하위'), findsOneWidget);
        expect(t.takeException(), isNull);

        // 하위 이름을 누르면 그 노드 상세, 돌아가기로 구조 편집
        await t.tap(find.text(h.st.tree.nodeOf(kid)!.name).first);
        await AppHarness.settle(t);
        expect(find.text('하위'), findsNothing);
        await t.tap(find.text('구조 편집으로 돌아가기'));
        await AppHarness.settle(t);
        expect(find.byKey(const ValueKey('tree_add_area')), findsOneWidget);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
