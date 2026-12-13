// 기능: 트래커 기록: 노드별 합계·시간순, 정렬
// 근거: CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54
// 옮기기 전: test/tracker_skeleton_test.dart
//
// 옮기기 전 머리말:
// 트래커 정리 묶음(2026-12-07 지시)
// - 기록 노드별 합계·시간순: 기록 0/1/30개 × 정렬, 마우스 이동에도 오류 없음
// - 셸: 본문은 화면 끝까지, 인셋은 누르는 요소만 피함
// - 공통 골격: 세 칸의 대상 칸·옵션 줄·조작 버튼 위치·크기 같음, 시계가 본문 높이를 채움
// - 결과 창: 가운데 팝업, 버튼 고정(과목 6개·구간 50개), 시험 취소는 기록 없이
import 'package:flutter/gestures.dart';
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
import 'package:study_tracker/models/domain_models.dart';

extension on AppStateNotifier {
  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  void setForTest(AppState s) => state = s;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  FakeViewPadding padding = FakeViewPadding.zero,
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = padding;
  t.view.viewPadding = padding;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  n.setPomoView(.dial);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

/// 기록 [count]개: 시드 트리의 노드를 돌아가며, 길이를 다르게
List<TrackerLogEntry> _logs(AppState st, int count) {
  final ids = [for (final n in st.nodes) n.id];
  final now = st.nowEpochMs;
  return [
    for (var i = 0; i < count; i++)
      TrackerLogEntry(
        id: 'test_log_$i',
        startMs: now - (i + 1) * 3600000,
        endMs: now - (i + 1) * 3600000 + (i % 7 + 1) * 600000,
        nodeId: ids.isEmpty ? null : ids[i % ids.length],
        isExam: i % 5 == 4,
      ),
  ];
}

/// 마우스를 화면 위로 격자 모양으로 지나가게 한다
Future<void> _sweepMouse(WidgetTester t, Size size) async {
  final g = await t.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  for (var y = 8.0; y < size.height; y += 37) {
    for (var x = 8.0; x < size.width; x += 53) {
      await g.moveTo(Offset(x, y));
    }
    await t.pump();
  }
  await g.removePointer();
}

void main() {
  group('트래커 기록: 노드별 합계·시간순, 기록 0/1/30개, 정렬, 마우스 이동', () {
    const timeSorts = ['최근 순', '오래된 순', '긴 순'];
    for (final count in [0, 1, 30]) {
      for (final sort in timeSorts) {
        testWidgets('기록 $count개 · 시간순 $sort → 노드별 합계(많은 순·적은 순)', (t) async {
          const size = Size(1280, 800);
          final (n, st) = await _launch(t, size: size, sub: TrackerSubTab.log);
          n.setForTest(st().copyWith(trackerLogs: _logs(st(), count)));
          await _settle(t);

          // 시간순 정렬 고르기
          await t.tap(find.byKey(const ValueKey('log_sort')));
          await _settle(t);
          await t.tap(find.text(sort).last);
          await _settle(t);
          await _sweepMouse(t, size);

          // 노드별 합계로(긴 순은 많은 순이 됨)
          await t.tap(find.text('노드별 합계'));
          await _settle(t);
          await _sweepMouse(t, size);
          for (final nodeSort in ['적은 순', '많은 순']) {
            await t.tap(find.byKey(const ValueKey('log_sort')));
            await _settle(t);
            await t.tap(find.text(nodeSort).last);
            await _settle(t);
            await _sweepMouse(t, size);
          }
          expect(t.takeException(), isNull);
          await _teardown(t);
        });
      }
    }
  });
}
