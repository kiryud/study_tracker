// 트래커 칸 포모도로 | 스톱워치 | 시험 | 기록 (2026-12-07 지시)
// - 포모도로 칸: 원판 | 카운트다운은 같은 측정·같은 시간 규격의 보기라 측정 중에도 바뀐다.
// - 스톱워치 칸: 구간 기록은 측정 데이터로 남고, 무엇이었는지 적을 수 있다.
// - 측정 중에는 다른 타이머 칸으로 못 간다(시험·기록은 간다).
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
  matching: find.ancestor(of: find.text(label), matching: find.byType(NavTabCell)),
);

void main() {
  group('포모도로 칸 계산: 원판과 카운트다운은 같은 규격', () {
    const svc = TimerService();
    const start = 1000000;
    TimerComputedViewLike v(PomodoroMode mode, double min, TimerKind kind) {
      final r = svc.computeView(
        kind: kind,
        pomoMode: mode,
        run: const ActiveTimerRun(startMs: start),
        nowMs: start + (min * 60 * 1000).round(),
        effectiveFocusMin: 25,
        effectiveBreakMin: 5,
      );
      return (clock: r.displayClock, frac: r.fraction, brk: r.isBreak, lap: r.lap);
    }

    test('사이클: 집중 중에는 집중 남은 시간', () {
      final r = v(.cycle, 10, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(15 * 60));
      expect(r.brk, isFalse);
      expect(r.frac, closeTo(10 / 25, 1e-9));
    });

    test('사이클: 휴식 중에는 휴식 남은 시간', () {
      final r = v(.cycle, 27, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(3 * 60));
      expect(r.brk, isTrue);
    });

    test('사이클: 다음 사이클 집중으로 돌아옴', () {
      final r = v(.cycle, 31, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(24 * 60));
      expect(r.brk, isFalse);
    });

    test('무중단: 지금 바퀴(집중+휴식 30분)의 남은 시간', () {
      final r = v(.nonStop, 35, .pomo);
      expect(r.clock, StudyDateUtils.formatCountdownClock(25 * 60));
      expect(r.lap, 2);
    });

    test('시작 전에는 집중 길이(사이클) / 바퀴 길이(무중단)', () {
      expect(v(.cycle, 0, .pomo).clock, '25:00');
      expect(v(.nonStop, 0, .pomo).clock, '30:00');
    });

    test('스톱워치는 지난 시간', () {
      expect(v(.cycle, 61, .stopwatch).clock, StudyDateUtils.formatClockSeconds(61 * 60));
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
    // 시간 규격(사이클 | 무중단)은 두 보기 공통이라 카운트다운에서도 보인다
    expect(find.text(PomodoroMode.cycle.label), findsOneWidget);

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
      expect(find.descendant(of: viewBar, matching: find.text(v.label)), findsNothing);
      expect(find.descendant(of: viewBar, matching: find.byTooltip(v.label)), findsOneWidget);
    }
    expect(find.descendant(of: viewBar, matching: find.byIcon(LucideIcons.clock)), findsOneWidget);
    expect(find.descendant(of: viewBar, matching: find.byType(LedDigitsIcon)), findsOneWidget);
    await _teardown(t);
  });

  testWidgets('좌우 스와이프로 보기 옮기기(시계·캡슐), 끝에서 멈춤, 측정 중에도', (t) async {
    final (n, st) = await _launch(t);
    n.startOrTogglePauseTimer();
    await _settle(t);
    final clock = find.byType(PomodoroDiscWidget);
    // 왼쪽으로 밀면 다음(카운트다운)
    await t.fling(clock, const Offset(-200, 0), 1000);
    await _settle(t);
    expect(st().pomoView, PomoView.countdown);
    expect(st().activeRun, isNotNull);
    // 끝에서 더 밀어도 그대로
    await t.fling(find.byType(DigitalClockDisplay), const Offset(-200, 0), 1000);
    await _settle(t);
    expect(st().pomoView, PomoView.countdown);
    // 캡슐을 오른쪽으로 밀면 이전(원판)
    final bar = find.byType(NavCapsuleBar).last;
    await t.ensureVisible(bar);
    await t.fling(bar, const Offset(200, 0), 1000);
    await _settle(t);
    expect(st().pomoView, PomoView.dial);
    await _teardown(t);
  });

  testWidgets('스톱워치는 스와이프해도 보기 그대로', (t) async {
    final (n, st) = await _launch(t);
    n.setTrackerSubTab(.stopwatch);
    await _settle(t);
    await t.fling(find.byType(DigitalClockDisplay), const Offset(-200, 0), 1000);
    await _settle(t);
    expect(st().pomoView, PomoView.dial);
    await _teardown(t);
  });

  testWidgets('측정 중에는 다른 타이머 칸으로 못 감, 시험·기록은 감', (t) async {
    final (n, st) = await _launch(t);
    n.startOrTogglePauseTimer();
    await _settle(t);

    await t.tap(_topCell('스톱워치'));
    await _settle(t);
    expect(st().trackerSubTab, TrackerSubTab.pomo);
    expect(find.text('측정 중에는 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.'), findsOneWidget);
    expect(n.setTrackerSubTab(.stopwatch), isFalse);

    expect(n.setTrackerSubTab(.log), isTrue);
    // 메뉴에서 다른 타이머 칸을 골라도 측정 중인 칸으로
    n.navigateTo(mainTab: .tracker, trackerSub: .stopwatch);
    expect(st().trackerSubTab, TrackerSubTab.pomo);

    n.stopActiveTimer();
    n.dismissStopResultWithoutSaving();
    expect(n.setTrackerSubTab(.stopwatch), isTrue);
    await _teardown(t);
  });

  testWidgets('스톱워치: 구간 기록·이름, 결과 창에서 고치고 기록에 저장', (t) async {
    final (n, st) = await _launch(t);
    n.setTrackerSubTab(.stopwatch);
    await _settle(t);
    // 측정 전에는 구간 기록을 못 누름
    expect(
      t.widget<ButtonStyleButton>(
        find.ancestor(of: find.text('구간 기록'), matching: find.bySubtype<ButtonStyleButton>()),
      ).onPressed,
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
    expect(laps[1].elapsedSeconds, greaterThanOrEqualTo(laps[0].elapsedSeconds));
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

typedef TimerComputedViewLike = ({String clock, double frac, bool brk, int lap});
