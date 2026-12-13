// 기능: 입력 화면: 연 곳으로 돌아감, 나가기 확인
// 근거: 근거 못 찾음
// 옮기기 전: test/input_host_y_test.dart
//
// 옮기기 전 머리말:
// issues_1208 Y: 입력 화면은 연 탭 안에 끼지 않는다(앱 바 제목 = 입력 이름,
// 하위 탭 줄 숨김), 저장·나가기면 연 곳으로, 내비로 나가면 손댄 내용만 확인.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

String _title(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('app_bar_title'))).data!;

final _dialog = find.text('작성 중인 내용이 저장되지 않아요. 나갈까요?');

/// 하단 내비의 [label] 탭
Finder _navTab(String label) =>
    find.descendant(of: find.byType(NavTabBar), matching: find.text(label));

/// 영역 관리에서 계획 입력을 연다
Future<AppHarness> _planFromAreas(WidgetTester t, {Size? size}) async {
  final h = await AppHarness.launch(t, size: size ?? const Size(390, 844));
  h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
  await AppHarness.settle(t);
  final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id));
  h.n.requestPlanner(PlanInputRequest(lane.id));
  await AppHarness.settle(t);
  return h;
}

void main() {
  tearDown(resetTestClock);

  testWidgets('영역 관리에서 연 계획 입력: 제목은 앱 바에 한 번, 하위 탭 줄 숨김', (t) async {
    final h = await _planFromAreas(t);
    expect(_title(t), '계획 입력');
    expect(find.text('계획 입력'), findsOneWidget, reason: '본문 큰 제목 없음');
    expect(find.text('영역 관리'), findsNothing);
    expect(find.byType(NavCapsuleBar), findsNothing);
    expect(find.textContaining('부터 시작하는 계획이에요'), findsNothing);
    expect(find.text('영역·노드'), findsOneWidget);
    expect(find.text('무엇을 (선택)'), findsOneWidget);
    expect(find.textContaining('1층'), findsNothing);
    expect(find.textContaining('2층'), findsNothing);
    expect(h.st.plannerSubTab, PlannerSubTab.areas);
    await h.dispose();
  });

  testWidgets('저장하면 연 곳(영역 관리)으로', (t) async {
    final h = await _planFromAreas(t);
    final before = h.st.bars.length;
    await t.enterText(find.byType(TextField).first, '새 계획 Y');
    await t.tap(find.text('저장'));
    await AppHarness.settle(t);
    expect(h.st.bars.length, before + 1);
    expect(_title(t), '영역 관리');
    expect(find.byType(NavCapsuleBar), findsOneWidget);
    expect(h.st.plannerSubTab, PlannerSubTab.areas);
    await h.dispose();
  });

  testWidgets('대시보드에서 연 계획 입력은 나가면 대시보드로', (t) async {
    final h = await AppHarness.launch(t);
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);
    final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id));
    h.n.requestPlanner(PlanInputRequest(lane.id));
    await AppHarness.settle(t);
    expect(_title(t), '계획 입력');
    await t.tap(find.byKey(const ValueKey('input_cancel')));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.dash);
    await h.dispose();
  });

  testWidgets('손대지 않았으면 내비로 바로 나가고, 입력은 남지 않는다', (t) async {
    final h = await _planFromAreas(t);
    await t.tap(_navTab('대시보드'));
    await AppHarness.settle(t);
    expect(_dialog, findsNothing);
    expect(h.st.mainTab, MainNavTab.dash);
    await t.tap(_navTab('플래너'));
    await AppHarness.settle(t);
    expect(_title(t), isNot('계획 입력'), reason: '입력 화면이 남지 않음');
    await h.dispose();
  });

  testWidgets('입력한 뒤 내비로 나가면 확인: 계속 작성은 그대로, 나가기는 버리고 이동', (t) async {
    final h = await _planFromAreas(t);
    await t.tap(find.byType(TextField).first);
    await t.enterText(find.byType(TextField).first, '쓰던 계획');
    await AppHarness.settle(t);
    final before = h.st.bars.length;
    await t.tap(_navTab('리마인더'));
    await AppHarness.settle(t);
    expect(_dialog, findsOneWidget);
    await t.tap(find.byKey(const ValueKey('input_leave_stay')));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.planner);
    expect(_title(t), '계획 입력');
    expect(find.text('쓰던 계획'), findsOneWidget);
    await t.tap(_navTab('리마인더'));
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('input_leave_go')));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.reminder);
    expect(h.st.bars.length, before, reason: '버림');
    h.n.selectMainTab(.planner);
    await AppHarness.settle(t);
    expect(_title(t), isNot('계획 입력'));
    await h.dispose();
  });

  testWidgets('앱 바 알림·뒤로가기도 같은 확인', (t) async {
    final h = await _planFromAreas(t);
    await t.tap(find.byType(TextField).first);
    await AppHarness.settle(t);
    await t.tap(find.byTooltip('알림'));
    await AppHarness.settle(t);
    expect(_dialog, findsOneWidget);
    await t.tap(find.byKey(const ValueKey('input_leave_stay')));
    await AppHarness.settle(t);
    // 시스템 뒤로가기(안드로이드·브라우저)
    await t.binding.handlePopRoute();
    await AppHarness.settle(t);
    expect(_dialog, findsOneWidget);
    await t.tap(find.byKey(const ValueKey('input_leave_go')));
    await AppHarness.settle(t);
    expect(_title(t), '영역 관리', reason: '뒤로가기는 입력에서 나가 연 곳으로');
    await h.dispose();
  });

  testWidgets('넓은 창의 좌측 내비도 같은 확인', (t) async {
    final h = await _planFromAreas(t, size: const Size(1280, 800));
    await t.tap(find.byType(TextField).first);
    await AppHarness.settle(t);
    await t.tap(find.text('대시보드').first);
    await AppHarness.settle(t);
    expect(_dialog, findsOneWidget);
    await t.tap(find.byKey(const ValueKey('input_leave_go')));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.dash);
    await h.dispose();
  });

  testWidgets('리마인더 투두 추가도 같은 틀: 앱 바 제목, 저장 뒤 리마인더', (t) async {
    final h = await AppHarness.launch(t);
    h.n.selectMainTab(.reminder);
    await AppHarness.settle(t);
    final add = find.widgetWithText(TextButton, '투두');
    await t.ensureVisible(add);
    await AppHarness.settle(t);
    await t.tap(add);
    await AppHarness.settle(t);
    expect(_title(t), '투두 추가');
    expect(find.text('투두 추가'), findsOneWidget);
    await t.tap(_navTab('대시보드'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.dash, reason: '손대지 않아 바로 나감');
    h.n.selectMainTab(.reminder);
    await AppHarness.settle(t);
    expect(_title(t), '리마인더');
    await h.dispose();
  });
}
