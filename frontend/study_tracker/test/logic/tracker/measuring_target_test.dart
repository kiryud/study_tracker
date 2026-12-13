import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/ui/widget/common/node_picker_sheet.dart';
import '../../flutter_test_config.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

extension on AppStateNotifier {
  /// 실제 시계를 [m]분 뒤로 옮기고 앱 시계를 맞춘다(앱은 실제 시계만 읽음)
  void advance(int m) {
    final next = AppClock.nowMs() + m * 60000;
    AppClock.nowMs = () => next;
    refreshClock();
  }
}

/// 폰 폭으로 트래커(포모도로 칸)를 띄운다. 예시 대상은 수능 › 28학년도 수능 › 수학 › 개념 학습.
Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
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
  n.setTrackerSubTab(.pomo);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  tearDown(() => resetTestClock());

  group('화면', () {
    // 2026-12-08: 트래커 화면의 계층별 시간 표시는 지움(계산은 그대로 —
    // '상위 합산 = 자손 구간 합' 등 위 테스트, 결과 창 계층별 시간).
    testWidgets('측정 중에도 트래커에 계층별 시간 표시 없음, 시계·버튼 위치 그대로', (t) async {
      final (n, _) = await _launch(t);
      n.setTrackerTarget(null);
      await _settle(t);
      final disc = t.getRect(find.byType(PageView));
      final play = t.getRect(find.byTooltip('시작'));
      n.setTrackerTarget(const TrackerTarget(nodeId: 'math'));
      n.startOrTogglePauseTimer();
      n.advance(3);
      await _settle(t);
      expect(find.byKey(const ValueKey('level_times')), findsNothing);
      expect(find.byTooltip('수학 멈추기'), findsNothing);
      expect(t.getRect(find.byType(PageView)), disc);
      expect(t.getRect(find.byTooltip('일시정지')), play);
      await _teardown(t);
    });

    testWidgets('측정 중 대상 칸: 지금 노드 자리에서 열고, 지금 → 앞으로 확인 후 옮김', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      n.advance(4);
      await _settle(t);
      await t.tap(find.text(st().formatTargetPath(st().trackerTarget)).first);
      await _settle(t);
      expect(find.text('재는 대상 옮기기'), findsOneWidget);
      // 지금 노드(개념 학습)가 고른 자리
      expect(
        t.widget<Text>(find.byKey(const ValueKey('picker_path'))).data,
        '수능 › 28학년도 수능 › 수학 › 개념 학습',
      );
      // 중간 노드(수학)로 올라가 고름
      await t.tap(find.byKey(const ValueKey('picker_trail_n_math')));
      await _settle(t);
      await t.tap(find.text('여기로 넘어가기'));
      await _settle(t);
      expect(find.text('수학로 넘어가기'), findsOneWidget);
      expect(find.text('지금'), findsOneWidget);
      expect(find.text('앞으로'), findsOneWidget);
      expect(find.text('수능 › 28학년도 수능 › 수학'), findsWidgets);
      expect(st().trackerTarget!.nodeId, 'math', reason: '확인 전에는 그대로');
      await t.tap(find.text('넘어가기'));
      await _settle(t);
      expect(st().trackerTarget!.nodeId, 'n_math');
      expect(st().activeRun!.segments.single.nodeId, 'math');
      await _teardown(t);
    });

    testWidgets('설정에서 확인 창을 끄면 고르는 즉시 옮김(뼈대 설계: 끄면 묻지 않고 바로 적용)', (t) async {
      final (n, st) = await _launch(t);
      expect(st().confirmTargetMove, isTrue, reason: '처음에는 매번 띄운다');
      n.updateTimerSettings(confirmTargetMove: false);
      // 저장했다 불러와도 그대로
      expect(
        AppState.initial()
            .mergePersisted(st().toPersistJson())
            .confirmTargetMove,
        isFalse,
      );
      n.startOrTogglePauseTimer();
      n.advance(4);
      await _settle(t);
      await t.tap(find.text(st().formatTargetPath(st().trackerTarget)).first);
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('picker_trail_n_math')));
      await _settle(t);
      await t.tap(find.text('여기로 넘어가기'));
      await _settle(t);
      expect(find.text('앞으로'), findsNothing);
      expect(st().trackerTarget!.nodeId, 'n_math');
      expect(st().activeRun!.segments.single.nodeId, 'math');
      await _teardown(t);
    });

    testWidgets('고르기 창 계획 연결 단계: 계획 막대만, 하드코딩된 오늘 할 일은 없음', (t) async {
      await _launch(t);
      TrackerTarget? picked;
      showNodePickerSheet(
        t.element(find.byType(Scaffold).first),
        start: 'math',
      ).then((v) => picked = v);
      await _settle(t);
      await t.tap(find.text('이 노드로 재기'));
      await _settle(t);
      expect(find.text('계획 연결 (선택)'), findsOneWidget);
      expect(find.text('오늘 하기로 한 것'), findsNothing);
      await t.tap(find.text('계획 연결 없이 시작'));
      await _settle(t);
      expect(picked?.nodeId, 'math');
      expect(picked?.barId, isNull);
      await _teardown(t);
    });

    testWidgets('고르기 창: 하위 칩(하위 개수)로 내려가 중간 노드 확정', (t) async {
      await _launch(t);
      TrackerTarget? picked;
      showNodePickerSheet(
        t.element(find.byType(Scaffold).first),
        allowPlanLink: false,
      ).then((v) => picked = v);
      await _settle(t);
      expect(find.text('영역을 골라요'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('picker_kid_A:수능')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('picker_kid_n28')));
      await _settle(t);
      // 하위 칩에 하위 개수(28학년도 수능 › 수학 아래 2개)
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('picker_kid_n_math')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      await t.tap(find.byKey(const ValueKey('picker_kid_n_math')));
      await _settle(t);
      await t.tap(find.text('이 노드로 재기'));
      await _settle(t);
      expect(picked?.nodeId, 'n_math');
      await _teardown(t);
    });
  });
}
