// 기능: 목표 그래프: 영역 고르기
// 근거: 근거 못 찾음
// 옮기기 전: test/goal_graph_area_o_test.dart
//
// 옮기기 전 머리말:
// issues_1208 O-4: 목표 그래프 영역 고르기(저장, 빈칸 없음), '› 1층 학습 대상'
// 삭제, 목표 칸과 영역의 연결(트리 노드 → 루트, 없으면 경로 글자)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
  await AppHarness.settle(t);
  return h;
}

String _shownArea(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('goal_crumb_root'))).data!;

void main() {
  for (final w in const [320.0, 600.0]) {
    testWidgets('$w 폭 1.3배: 영역 이름 칸이 비지 않고 넘치지 않음', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await _open(t, size: Size(w, 800));
      expect(_shownArea(t), isNotEmpty);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
