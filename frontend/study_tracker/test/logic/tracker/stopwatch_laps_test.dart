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

void main() {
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
}

typedef TimerComputedViewLike = ({
  String clock,
  double frac,
  bool brk,
  int lap,
});
