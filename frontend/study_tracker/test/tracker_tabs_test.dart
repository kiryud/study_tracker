// 트래커 칸 포모도로 | 스톱워치 | 시험 | 기록 (2026-12-07 지시)
// - 포모도로 칸: 원판 | 카운트다운은 같은 측정·같은 시간 규격의 보기라 측정 중에도 바뀐다.
// - 스톱워치 칸: 구간 기록은 측정 데이터로 남고, 무엇이었는지 적을 수 있다.
// - 측정 중에는 다른 타이머 칸으로 못 간다(시험·기록은 간다).
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/feature/timer/service/timer_service.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_skeleton.dart';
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

/// 위 캡슐(트래커 칸)의 [label] 칸
Finder _topCell(String label) => find.descendant(
  of: find.byType(NavCapsuleBar).first,
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byType(NavTabCell),
  ),
);

void main() {
  group('포모도로 칸 계산: 원판과 카운트다운은 같은 규격', () {
    const svc = TimerService();
    const start = 1000000;
    TimerComputedViewLike v(bool withBreak, double min, TimerKind kind) {
      final r = svc.computeView(
        kind: kind,
        withBreak: withBreak,
        run: const ActiveTimerRun(startMs: start),
        nowMs: start + (min * 60 * 1000).round(),
        effectiveFocusMin: 25,
        effectiveBreakMin: 5,
      );
      return (
        clock: r.displayClock,
        frac: r.fraction,
        brk: r.isBreak,
        lap: r.lap,
      );
    }

    test('휴식 켬: 집중 중에는 집중 남은 시간', () {
      final r = v(true, 10, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(15 * 60));
      expect(r.brk, isFalse);
      expect(r.frac, closeTo(10 / 25, 1e-9));
    });

    test('휴식 켬: 휴식 중에는 휴식 남은 시간', () {
      final r = v(true, 27, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(3 * 60));
      expect(r.brk, isTrue);
    });

    test('휴식 켬: 다음 사이클 집중으로 돌아옴', () {
      final r = v(true, 31, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(24 * 60));
      expect(r.brk, isFalse);
    });

    test('휴식 끔: 지금 바퀴(집중+휴식 30분)의 남은 시간', () {
      final r = v(false, 35, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(25 * 60));
      expect(r.lap, 2);
    });

    test('시작 전에는 집중 길이(휴식 켬) / 바퀴 길이(휴식 끔)', () {
      expect(v(true, 0, .pomo).clock, '25:00');
      expect(v(false, 0, .pomo).clock, '30:00');
    });

    test('스톱워치는 지난 시간', () {
      expect(
        v(true, 61, .stopwatch).clock,
        StudyDateUtils.formatClockSeconds(61 * 60),
      );
    });
  });

  testWidgets('위 캡슐은 포모도로 | 스톱워치 | 시험 | 기록', (t) async {
    final (_, st) = await _launch(t);
    for (final sub in TrackerSubTab.values) {
      expect(_topCell(sub.label), findsOneWidget, reason: sub.label);
    }
    await t.tap(_topCell('스톱워치'));
    await _settle(t);
    expect(st().trackerSubTab, TrackerSubTab.stopwatch);
    expect(find.text('구간 기록'), findsOneWidget);
    expect(find.byTooltip('카운트다운'), findsNothing, reason: '보기 캡슐은 포모도로 칸에만');
    await _teardown(t);
  });

  testWidgets('포모도로 칸: 측정 중 원판 ↔ 카운트다운, 측정은 그대로', (t) async {
    final (n, st) = await _launch(t);
    n.startOrTogglePauseTimer();
    await _settle(t);
    final run = st().activeRun!;
    expect(run.kind, TimerKind.pomo);
    expect(find.byType(PomodoroDiscWidget), findsOneWidget);

    await t.ensureVisible(find.byTooltip('카운트다운'));
    await t.tap(find.byTooltip('카운트다운'));
    await _settle(t);
    expect(st().pomoView, PomoView.countdown);
    expect(st().activeRun!.startMs, run.startMs, reason: '같은 측정');
    expect(find.byType(PomodoroDiscWidget), findsNothing);
    expect(find.byType(DigitalClockDisplay), findsOneWidget);
    // 시간 규격(휴식 켬·끔)은 두 보기 공통이라 카운트다운에서도 보인다
    expect(find.text('휴식'), findsOneWidget);

    await t.tap(find.byTooltip('포모도로').last);
    await _settle(t);
    expect(st().pomoView, PomoView.dial);
    expect(st().activeRun!.startMs, run.startMs);
    await _teardown(t);
  });

  testWidgets('보기 캡슐은 아이콘만: 시계 | LED 숫자', (t) async {
    await _launch(t);
    final viewBar = find.byType(NavCapsuleBar).last;
    for (final v in PomoView.values) {
      expect(
        find.descendant(of: viewBar, matching: find.text(v.label)),
        findsNothing,
      );
      expect(
        find.descendant(of: viewBar, matching: find.byTooltip(v.label)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: viewBar, matching: find.byIcon(LucideIcons.clock)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: viewBar, matching: find.byType(LedDigitsIcon)),
      findsOneWidget,
    );
    await _teardown(t);
  });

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

  testWidgets('스톱워치 세로: 숫자 → 버튼 → 구간 기록 → 구간 목록(남는 높이)', (t) async {
    final (n, _) = await _launch(t);
    n.setTrackerTarget(null);
    n.setTrackerSubTab(.stopwatch);
    n.startOrTogglePauseTimer();
    await _settle(t);
    final digits = t.getRect(find.byType(DigitalClockDisplay));
    final list = t.getRect(find.byKey(const ValueKey('sw_lap_list')));
    final lapBtn = t.getRect(find.text('구간 기록'));
    final stop = t.getRect(find.byTooltip('정지'));
    expect(digits.bottom, lessThanOrEqualTo(stop.top));
    expect(
      stop.bottom,
      lessThanOrEqualTo(lapBtn.top),
      reason: '구간 기록은 실행 버튼 아래',
    );
    expect(lapBtn.bottom, lessThanOrEqualTo(list.top));
    // 아래 영역은 남는 높이 전부, 목록은 그중 구간 기록 버튼 아래 전부
    final below = t.getRect(find.byKey(TrackerSkeleton.belowKey));
    expect(below.height, greaterThanOrEqualTo(TrackerSkeleton.minBelowStacked));
    expect(list.bottom, below.bottom);
    expect(list.top, closeTo(lapBtn.bottom, 16));
    // 목록은 하단 내비 바로 위까지
    final nav = t.getRect(find.byType(NavTabBar));
    expect(nav.top - list.bottom, lessThan(1));
    await _teardown(t);
  });

  testWidgets('스톱워치 구간 55개: 최신이 맨 아래, 목록 안에서만 스크롤, 숫자·버튼 그대로', (t) async {
    final (n, st) = await _launch(t);
    n.setTrackerSubTab(.stopwatch);
    n.startOrTogglePauseTimer();
    await _settle(t);
    final listFinder = find.byKey(const ValueKey('sw_lap_list'));
    Map<String, Rect> fixed() => {
      '숫자': t.getRect(find.byType(DigitalClockDisplay)),
      '구간 기록': t.getRect(find.text('구간 기록')),
      '정지': t.getRect(find.byTooltip('정지')),
      '일시정지': t.getRect(find.byTooltip('일시정지')),
      '목록': t.getRect(listFinder),
    };
    final before = fixed();

    for (var i = 0; i < 55; i++) {
      n.recordStopwatchLap();
    }
    await _settle(t);
    expect(st().activeRun!.laps.length, 55);
    expect(fixed(), before);

    // 새 구간이 맨 아래에 붙고 목록은 맨 아래로 내려가 있음(최신 = 구간 55)
    final rows = find.descendant(
      of: listFinder,
      matching: find.byType(TextFormField),
    );
    expect(t.widget<TextFormField>(rows.last).initialValue, '구간 55');
    expect(
      t.getRect(rows.last).bottom,
      lessThanOrEqualTo(before['목록']!.bottom),
    );
    expect(
      find.widgetWithText(TextFormField, '구간 1'),
      findsNothing,
      reason: '영역 밖은 안 그림',
    );

    // 목록 안에서 끝까지 올리면 구간 1, 숫자·버튼은 그대로
    await t.scrollUntilVisible(
      find.widgetWithText(TextFormField, '구간 1'),
      -300,
      scrollable: find
          .descendant(of: listFinder, matching: find.byType(Scrollable))
          .first,
    );
    await _settle(t);
    expect(find.widgetWithText(TextFormField, '구간 1'), findsOneWidget);
    expect(fixed(), before);

    // 위에 새로 들어와도 아래 줄의 이름 칸이 섞이지 않음
    n.renameStopwatchLap(0, '첫 구간');
    await _settle(t);
    expect(st().activeRun!.laps.first.name, '첫 구간');
    expect(st().activeRun!.laps.last.name, '구간 55');
    await _teardown(t);
  });

  testWidgets('측정 중에는 다른 측정 칸(스톱워치·시험)으로 못 감, 기록은 감', (t) async {
    final (n, st) = await _launch(t);
    n.startOrTogglePauseTimer();
    await _settle(t);

    await t.tap(_topCell('스톱워치'));
    await _settle(t);
    expect(st().trackerSubTab, TrackerSubTab.pomo);
    expect(find.text('측정 중에는 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.'), findsOneWidget);
    expect(n.setTrackerSubTab(.stopwatch), TrackerBlock.measuring);
    expect(n.setTrackerSubTab(.exam), TrackerBlock.measuring);

    expect(n.setTrackerSubTab(.log), isNull);
    // 메뉴에서 다른 타이머 칸을 골라도 측정 중인 칸으로
    n.navigateTo(mainTab: .tracker, trackerSub: .stopwatch);
    expect(st().trackerSubTab, TrackerSubTab.pomo);

    n.stopActiveTimer();
    n.dismissStopResultWithoutSaving();
    expect(n.setTrackerSubTab(.stopwatch), isNull);
    await _teardown(t);
  });

  testWidgets('스톱워치: 구간 기록·이름, 결과 창에서 고치고 기록에 저장', (t) async {
    final (n, st) = await _launch(t);
    n.setTrackerSubTab(.stopwatch);
    await _settle(t);
    // 측정 전에는 구간 기록을 못 누름
    expect(
      t
          .widget<ButtonStyleButton>(
            find.ancestor(
              of: find.text('구간 기록'),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .onPressed,
      isNull,
    );

    n.startOrTogglePauseTimer();
    await t.pump(const Duration(seconds: 1));
    expect(st().activeRun!.kind, TimerKind.stopwatch);
    await t.tap(find.text('구간 기록'));
    await t.pump(const Duration(milliseconds: 600));
    n.recordStopwatchLap();
    await _settle(t);
    var laps = st().activeRun!.laps;
    expect(laps.map((l) => l.name), ['구간 1', '구간 2']);
    expect(
      laps[1].elapsedSeconds,
      greaterThanOrEqualTo(laps[0].elapsedSeconds),
    );
    expect(laps.every((l) => l.subject == null), isTrue);

    // 측정 화면에서 무엇이었는지 적기
    await t.enterText(find.widgetWithText(TextFormField, '구간 1'), '개념 정리');
    await _settle(t);
    expect(st().activeRun!.laps[0].name, '개념 정리');

    // 일시정지 중에는 구간을 안 끊음
    n.startOrTogglePauseTimer();
    n.recordStopwatchLap();
    expect(st().activeRun!.laps.length, 2);

    // 멈추면 결과 창에 구간, 거기서 고친 것도 저장된다
    n.stopActiveTimer();
    await _settle(t);
    expect(find.text('구간 2개'), findsOneWidget);
    expect(st().pendingStopResult!.laps.length, 2);
    n.renameStopwatchLap(1, '오답 풀이');
    expect(st().pendingStopResult!.laps[1].name, '오답 풀이');

    final before = st().trackerLogs.length;
    n.finalizeStopResult(registerToPlanner: false);
    final log = st().trackerLogs.last;
    expect(st().trackerLogs.length, before + 1);
    expect(log.laps.map((l) => l.name), ['개념 정리', '오답 풀이']);

    // 저장·불러오기 왕복
    final back = TrackerLogEntry.fromJson(log.toJson());
    expect(back.laps, log.laps);
    await _teardown(t);
  });

  testWidgets('추천 습관 바로 시작은 스톱워치 칸', (t) async {
    final (n, st) = await _launch(t);
    final lane = st().lanes.first;
    n.startSuggestedHabitTimer(laneId: lane.id, barId: 'b2');
    expect(st().trackerSubTab, TrackerSubTab.stopwatch);
    expect(st().activeRun!.kind, TimerKind.stopwatch);
    await _teardown(t);
  });
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
