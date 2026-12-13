// 기능: 트래커 보기 스와이프
// 근거: 근거 못 찾음
// 옮기기 전: test/tracker_tabs_test.dart
//
// 옮기기 전 머리말:
// 트래커 칸 포모도로 | 스톱워치 | 시험 | 기록 (2026-12-07 지시)
// - 포모도로 칸: 원판 | 카운트다운은 같은 측정·같은 시간 규격의 보기라 측정 중에도 바뀐다.
// - 스톱워치 칸: 구간 기록은 측정 데이터로 남고, 무엇이었는지 적을 수 있다.
// - 측정 중에는 다른 타이머 칸으로 못 간다(시험·기록은 간다).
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
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 폰 폭으로 트래커를 띄우고 notifier·state 읽기를 돌려준다.
Future<(AppStateNotifier, AppState Function())> _launch(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(390, 844);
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
  group('보기 스와이프: 시계는 PageView, 캡슐과 양방향', () {
    /// 시계 칸(PageView) 가운데
    Offset pager(WidgetTester t) => t.getCenter(find.byType(PageView));
    Rect play(WidgetTester t) => t.getRect(
      find.byTooltip(find.byTooltip('일시정지').evaluate().isEmpty ? '시작' : '일시정지'),
    );

    testWidgets('느린 드래그: 손가락을 따라 움직이고, 놓으면 넘어감(측정 중, 버튼 제자리)', (t) async {
      final (n, st) = await _launch(t);
      n.startOrTogglePauseTimer();
      await _settle(t);
      final before = play(t);
      final discLeft = t.getRect(find.byType(PomodoroDiscWidget)).left;

      // 반 쪽이 안 되게 끌고 멈췄다 놓으면 제자리로
      final short = await t.startGesture(pager(t));
      for (var i = 0; i < 6; i++) {
        await short.moveBy(const Offset(-10, 0));
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.pump(const Duration(milliseconds: 300));
      await short.up();
      await _settle(t);
      await t.pump(const Duration(seconds: 1)); // 되돌아가는 애니메이션
      expect(st().pomoView, PomoView.dial);
      expect(
        t.getRect(find.byType(PomodoroDiscWidget)).left,
        closeTo(discLeft, 0.5),
      );

      final g = await t.startGesture(pager(t));
      double? leftAt10;
      for (var i = 0; i < 20; i++) {
        await g.moveBy(const Offset(-12, 0));
        await t.pump(const Duration(milliseconds: 100));
        if (i == 9) leftAt10 = t.getRect(find.byType(PomodoroDiscWidget)).left;
      }
      // 끄는 중: 원판이 손가락만큼 왼쪽으로. 측정 중에는 계층별 시간이 몸통
      // 아래에 붙어 세로 스크롤과 겨루므로 처음 터치 슬롭만큼은 늦게 따라온다.
      final left = t.getRect(find.byType(PomodoroDiscWidget)).left;
      expect(left, closeTo(leftAt10! - 120, 1), reason: '잡힌 뒤로는 손가락과 1:1');
      expect(
        left,
        inInclusiveRange(discLeft - 240, discLeft - 240 + kTouchSlop + 6),
      );
      expect(play(t), before, reason: '버튼은 넘겨도 제자리');
      // 멈췄다 놓음: 속도 없이 끈 거리(반 쪽 넘음)만으로 넘어가야 함
      await t.pump(const Duration(milliseconds: 300));
      await g.up();
      await _settle(t);
      expect(st().pomoView, PomoView.countdown);
      expect(find.byType(DigitalClockDisplay), findsOneWidget);
      expect(st().activeRun, isNotNull);
      expect(play(t), before);
      // 보기 캡슐 선택도 따라 바뀜
      final cd = find.descendant(
        of: find.byType(NavCapsuleBar).last,
        matching: find.byTooltip(PomoView.countdown.label),
      );
      expect(
        t
            .widget<NavTabCell>(
              find.ancestor(of: cd, matching: find.byType(NavTabCell)),
            )
            .item
            .selected,
        isTrue,
      );
      await _teardown(t);
    });

    testWidgets('빠른 플링: 짧게 튕겨도 넘어가고, 끝에서는 멈춤', (t) async {
      final (_, st) = await _launch(t);
      await t.flingFrom(pager(t), const Offset(-60, 0), 1500);
      await _settle(t);
      expect(st().pomoView, PomoView.countdown);
      await t.flingFrom(pager(t), const Offset(-60, 0), 1500);
      await _settle(t);
      expect(st().pomoView, PomoView.countdown, reason: '마지막 쪽');
      await t.flingFrom(pager(t), const Offset(60, 0), 1500);
      await _settle(t);
      expect(st().pomoView, PomoView.dial);
      await _teardown(t);
    });

    testWidgets('트랙패드: 네이티브(PanZoom) 드래그', (t) async {
      final (_, st) = await _launch(t);
      final g = await t.createGesture(kind: PointerDeviceKind.trackpad);
      await g.panZoomStart(pager(t));
      for (var i = 1; i <= 20; i++) {
        await g.panZoomUpdate(pager(t), pan: Offset(-12.0 * i, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.panZoomEnd();
      await _settle(t);
      expect(st().pomoView, PomoView.countdown);
      await _teardown(t);
    });

    testWidgets('트랙패드: 웹 휠 신호(PointerScrollEvent), 관성은 한 쪽으로 끝', (t) async {
      final (_, st) = await _launch(t);
      Future<void> wheel(double dx, int ms, {double dy = 0}) async {
        t.binding.handlePointerEvent(
          PointerScrollEvent(
            position: pager(t),
            kind: PointerDeviceKind.trackpad,
            scrollDelta: Offset(dx, dy),
            timeStamp: Duration(milliseconds: ms),
          ),
        );
        await t.pump(const Duration(milliseconds: 16));
      }

      // 세로 휠은 보기를 안 바꿈
      await wheel(0, 0, dy: 80);
      await wheel(5, 16, dy: 80);
      expect(st().pomoView, PomoView.dial);

      // 두 손가락 왼쪽: 쌓여서 40을 넘으면 다음 쪽
      await wheel(25, 1000);
      expect(st().pomoView, PomoView.dial, reason: '아직 40 안 됨');
      await wheel(25, 1016);
      await _settle(t);
      expect(st().pomoView, PomoView.countdown);
      // 같은 몸짓의 관성(250ms 안에 이어짐)은 버림: 반대로 와도 안 돌아감
      for (var i = 1; i <= 10; i++) {
        await wheel(-30, 1016 + i * 20);
      }
      expect(st().pomoView, PomoView.countdown);
      // 끊긴 뒤 새 몸짓: 오른쪽으로 이전 쪽
      await wheel(-50, 2000);
      await _settle(t);
      expect(st().pomoView, PomoView.dial);
      expect(find.byType(PomodoroDiscWidget), findsOneWidget);
      await _teardown(t);
    });

    testWidgets('보기 캡슐: 누르면 그 쪽으로 넘어가고, 천천히 끌어도 옮겨짐', (t) async {
      final (_, st) = await _launch(t);
      final bar = find.byType(NavCapsuleBar).last;
      await t.ensureVisible(bar);
      await t.tap(
        find.descendant(
          of: bar,
          matching: find.byTooltip(PomoView.countdown.label),
        ),
      );
      await _settle(t);
      expect(st().pomoView, PomoView.countdown);
      expect(
        find.byType(DigitalClockDisplay),
        findsOneWidget,
        reason: '시계 쪽도 넘어감',
      );
      expect(find.byType(PomodoroDiscWidget), findsNothing);

      // 캡슐을 오른쪽으로 천천히(속도 거의 0) 끌면 이전
      final g = await t.startGesture(t.getCenter(bar));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(5, 0));
        await t.pump(const Duration(milliseconds: 100));
      }
      await g.up();
      await _settle(t);
      expect(st().pomoView, PomoView.dial);
      expect(find.byType(PomodoroDiscWidget), findsOneWidget);
      await _teardown(t);
    });
  });

  testWidgets('스톱워치는 스와이프해도 보기 그대로', (t) async {
    final (n, st) = await _launch(t);
    n.setTrackerSubTab(.stopwatch);
    await _settle(t);
    expect(find.byType(PageView), findsNothing);
    await t.fling(
      find.byType(DigitalClockDisplay),
      const Offset(-200, 0),
      1000,
    );
    await _settle(t);
    expect(st().pomoView, PomoView.dial);
    await _teardown(t);
  });
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
