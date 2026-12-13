// 기능: 대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기
// 근거: 근거 못 찾음
// 옮기기 전: test/av_fixes_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이·
// 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸
// 포커스 유지.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

Future<AppHarness> _dashSettings(WidgetTester t, List<String> ids) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  h.n.setDashboardWidgets(ids);
  h.n.selectMainTab(.dash);
  await AppHarness.settle(t);
  appRouter.push(AppPage.dashboardSettings.path);
  await AppHarness.settle(t);
  return h;
}

/// 손잡이를 잡고 [dy]만큼 천천히 끈 뒤 놓는다
Future<void> _dragGrip(WidgetTester t, String id, double dy) async {
  final g = await t.startGesture(
    t.getCenter(find.byKey(ValueKey('dash_grip_$id'))),
  );
  await t.pump(const Duration(milliseconds: 50));
  const steps = 20;
  for (var i = 0; i < steps; i++) {
    await g.moveBy(Offset(0, dy / steps));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await AppHarness.settle(t);
}

void main() {
  tearDown(resetTestClock);

  group('대시보드 설정', () {
    testWidgets('기본 끌기 손잡이 없이 왼쪽 손잡이 하나, 손잡이로 순서 바꾸기', (t) async {
      final h = await _dashSettings(t, const ['study', 'check', 'move']);
      final list = t.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      expect(list.buildDefaultDragHandles, isFalse);
      expect(find.byIcon(Icons.drag_handle), findsNothing);
      // 손잡이는 줄 왼쪽(× 버튼과 떨어져 있음)
      final grip = t.getRect(find.byKey(const ValueKey('dash_grip_check')));
      final x = t.getRect(find.byTooltip('확인 필요 빼기').first);
      expect(grip.right, lessThan(x.left));
      // 'move'를 맨 위로
      final rowH = t.getRect(find.byKey(const ValueKey('study'))).height;
      await _dragGrip(t, 'move', -rowH * 2.2);
      expect(h.st.dashboardWidgets.first, 'move');
      expect(h.st.dashboardWidgets.toSet(), {'study', 'check', 'move'});
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('배치된 위젯을 목록 아래(배치되지 않은 구역)로 끌어내려 놓으면 빠진다', (t) async {
      final h = await _dashSettings(t, const ['study', 'check']);
      final unplacedTitle = t.getRect(find.text('배치되지 않은 위젯'));
      final from = t.getCenter(find.byKey(const ValueKey('dash_grip_study')));
      await _dragGrip(t, 'study', unplacedTitle.bottom + 20 - from.dy);
      expect(h.st.dashboardWidgets, ['check']);
      // 빠진 위젯은 배치되지 않은 구역에 '넣기'로 다시 보인다
      expect(find.byKey(const ValueKey('dash_grip_study')), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('목록 안에서 놓으면 빠지지 않는다', (t) async {
      final h = await _dashSettings(t, const ['study', 'check']);
      final rowH = t.getRect(find.byKey(const ValueKey('study'))).height;
      await _dragGrip(t, 'study', rowH * 0.9);
      expect(h.st.dashboardWidgets.toSet(), {'study', 'check'});
      await h.dispose();
    });
  });
}
