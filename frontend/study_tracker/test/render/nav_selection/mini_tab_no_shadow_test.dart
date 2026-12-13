// 기능: 트래커 미니 탭: 그림자 없음
// 근거: 근거 못 찾음
// 옮기기 전: test/tracker_controls_test.dart
//
// 옮기기 전 머리말:
// 트래커 조작 버튼·결과 창 중 칸 전환·가로 폰 시트(2026-12-07 지시)
// - 버튼: [취소][시작·일시정지][정지], 취소·정지는 측정 중에만. 취소는 확인 창 뒤 버림.
// - 측정 결과 창이 떠 있으면 트래커 칸을 바꾸지 못함(모든 칸 같은 규칙).
// - 스톱워치 시계와 구간 목록 사이에 계층별 시간 없음, 미니 탭 캡슐에 그림자 없음.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  testWidgets('미니 탭 캡슐에 그림자 없음', (t) async {
    await _launch(t);
    final boxes = t
        .widgetList<Container>(
          find.descendant(
            of: find.byType(NavCapsuleBar).first,
            matching: find.byType(Container),
          ),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>();
    expect(
      boxes.every((d) => d.boxShadow == null || d.boxShadow!.isEmpty),
      isTrue,
    );
    await _teardown(t);
  });
}
