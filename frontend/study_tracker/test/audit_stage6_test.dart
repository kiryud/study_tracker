// 감사(spec/audit_gemini_1207.md) 6단계: CLAUDE.md 규칙 위반(하드코딩 등) 재현 테스트
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/occupancy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';
import 'package:study_tracker/ui/pages/planner/planner_page.dart';
import 'package:study_tracker/ui/widget/common/help_sheet.dart';
import 'package:study_tracker/ui/widget/common/node_picker_sheet.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

import 'package:study_tracker/ui/pages/tracker/tracker_page.dart';
import 'helpers/app_harness.dart';
import 'helpers/test_data.dart';

void main() {
  group('점유 시간은 기간 템플릿에서', () {
    test('칸 글자 "이름 시작–끝"을 읽음', () {
      expect(parseTemplateCell('수업 9–13'), (title: '수업', s: 540, e: 780));
      expect(parseTemplateCell('근무 14:30-20'), (title: '근무', s: 870, e: 1200));
      expect(parseTemplateCell('공강'), isNull);
      expect(parseTemplateCell(''), isNull);
    });

    testWidgets('템플릿이 없으면 점유 블록 없음, 기간 안 그 요일에만 블록', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      // 예시 템플릿 기간 밖의 날
      final today = h.st.todayIndex + 7 * 60;
      expect(h.st.occupiedOn(today), isEmpty);

      final wd = ((today % 7) + 7) % 7;
      h.n.addPeriodTemplate(
        name: '계절학기',
        startDay: today - 1,
        endDay: today + 1,
        days: [for (var k = 0; k < 7; k++) k == wd ? '수업 9–13' : ''],
        note: '',
      );
      expect(
        [for (final o in h.st.occupiedOn(today)) (o.title, o.s, o.e)],
        [('수업', 540, 780)],
      );
      expect(h.st.occupiedOn(today + 7), isEmpty, reason: '기간 밖');
      expect(h.st.occupiedOn(today + 1), isEmpty, reason: '다른 요일');

      h.n.selectMainTab(.planner);
      h.n.setPlannerSubTab(.planner);
      h.n.setCalendarViewMode(.day);
      h.n.setCalendarCursorDay(today);
      await AppHarness.settle(t);
      expect(find.text('잠'), findsNothing);
      expect(find.text('통학'), findsNothing);
      // 뼈대 설계: "수업 · 2학기"처럼 칸 이름 · 템플릿 이름
      expect(find.text('수업 · 계절학기'), findsWidgets);
      await h.dispose();
    });

    test('템플릿 기간 표시는 날짜에서', () {
      final tp = PeriodTemplate(
        id: 'x',
        name: 'n',
        startDay: StudyDateUtils.dayIndexFromIso('2026-09-01'),
        endDay: StudyDateUtils.dayIndexFromIso('2026-12-19'),
        note: '메모',
        colorHex: '#000000',
        days: const ['', '', '', '', '', '', ''],
      );
      expect(tp.periodText, '9월 1일 ~ 12월 19일 · 메모');
    });
  });

  testWidgets('주·일 보기의 지금 시각 선은 실제 시계를 따름', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.day);
    h.n.setCalendarCursorDay(h.st.todayIndex);
    await AppHarness.settle(t);
    final line = find.byKey(const ValueKey('now_line'));
    final y1 = t.getTopLeft(line).dy;
    await h.advance(3600 * 1000, stepMs: 60 * 1000);
    await AppHarness.settle(t);
    expect(t.getTopLeft(line).dy, greaterThan(y1));
    await h.dispose();
  });

  group('글자·숫자는 데이터에서', () {
    test('회고 "지금 기준"은 저장한 조건으로 다시 계산(지어낸 +70분 없음)', () {
      final st0 = TestData.seedState();
      final today = st0.todayIndex;
      final u = RetroUnit(
        kind: 'time',
        condition: RetroCondition(fromDay: today - 6, toDay: today),
        totalMinutes: 0,
      );
      final now = retroNow(st0, u)!;
      expect(now.minutes, totalMinutes(st0, today - 6, today).round());
      expect(
        retroNow(st0, const RetroUnit(kind: 'time', totalMinutes: 5)),
        isNull,
        reason: '조건이 없으면 다시 계산 못 함',
      );
    });

    test('다음 주 계획 없는 영역은 계획에서 계산', () {
      final st0 = TestData.seedState();
      final from = st0.weekStartOf(st0.todayIndex) + 7;
      final empty = areasWithoutPlan(st0, from, from + 6);
      for (final r in st0.areaRootsAt(from)) {
        final has =
            st0.bars.any(
              (b) =>
                  b.startDay <= from + 6 &&
                  b.endDay >= from &&
                  st0.tree.rootOf(b.laneId)?.id == r.id,
            ) ||
            st0.schedules.any(
              (x) =>
                  st0.scheduleDayOf(x) >= from &&
                  st0.scheduleDayOf(x) <= from + 6 &&
                  st0.tree.rootOf(x.laneId)?.id == r.id,
            );
        expect(empty.contains(r), !has, reason: r.name);
      }
      expect(areasWithoutPlan(AppState.initial(), from, from + 6), isEmpty);
    });

    test('간트 범위는 계획과 오늘을 품는 주들', () {
      final st0 = TestData.seedState();
      final r = ganttRange(st0);
      expect(r.from <= st0.todayIndex && st0.todayIndex <= r.to, isTrue);
      for (final b in st0.bars) {
        expect(r.from <= b.startDay && b.endDay <= r.to, isTrue);
      }
      expect(r.from, st0.weekStartOf(r.from));
      final empty = ganttRange(AppState.initial());
      expect(empty.to - empty.from, 6);
    });

    test('동기화 줄은 마지막으로 올린 때에서', () {
      const never = UserAccount(uuid: 'u', userId: 'u', nickname: 'n');
      expect(never.syncText, '동기화 기록 없음');
      final at = StudyDateUtils.epochMsAt(
        StudyDateUtils.dayIndexFromIso('2026-12-03'),
        14 * 60 + 5,
      );
      expect(never.copyWith(lastSyncMs: at).syncText, '12월 3일 14:05 마지막 동기화');
    });
  });

  testWidgets('새 계획의 분량은 사용자가 넣은 값(없으면 0, 지어내지 않음)', (t) async {
    final h = await AppHarness.launch(t);
    final lane = h.st.lanes.first.id;
    final today = h.st.todayIndex;
    h.n.addPlanFromInput(
      laneId: lane,
      kind: '해야 하는 것',
      title: '분량 없음',
      startDay: today,
      endDay: today,
    );
    final none = h.st.bars.firstWhere((b) => b.title == '분량 없음');
    expect((none.total, none.unit), (0, ''));
    h.n.addPlanFromInput(
      laneId: lane,
      kind: '해야 하는 것',
      title: '분량 있음',
      startDay: today,
      endDay: today,
      total: 6,
      unit: '단원',
    );
    final some = h.st.bars.firstWhere((b) => b.title == '분량 있음');
    expect((some.total, some.unit), (6, '단원'));
    await h.dispose();
  });

  testWidgets('스낵바 글자는 한 줄 말줄임', (t) async {
    final h = await AppHarness.launch(t, size: const Size(320, 640));
    final ctx = t.element(find.byType(Scaffold).first);
    ctx.showAppSnackBar('아주 긴 안내 문장이 이어집니다. ' * 6);
    await t.pump(const Duration(milliseconds: 300));
    final text = t.widget<Text>(
      find
          .descendant(of: find.byType(SnackBar), matching: find.byType(Text))
          .first,
    );
    expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
    await t.pump(const Duration(seconds: 5));
    await h.dispose();
  });

  testWidgets('전체화면 타이머를 돌리면 원판 크기를 돌린 뒤의 칸에 맞춤(세로 폰을 눕힘)', (t) async {
    // 세로 폰 390×844: 돌리면 칸이 844×390(가로)라 높이 390에 맞아야 함
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(.pomo);
    h.n.setPomoView(.dial);
    h.n.setTimerFullscreen(true);
    await AppHarness.settle(t);
    double disc() =>
        t.widget<PomodoroDiscWidget>(find.byType(PomodoroDiscWidget).last).size;
    final upright = disc();
    h.n.toggleFullscreenRotation();
    await AppHarness.settle(t);
    final turned = disc();
    // issues_1208 G: 원판은 짧은 변 × 비율 하나로만(버튼 자리를 빼지 않음).
    // 돌려도 짧은 변은 390이라 같은 크기.
    const want = 390 * FullscreenTimerOverlay.clockRatio;
    expect(upright, closeTo(want, 0.01));
    expect(turned, closeTo(want, 0.01));
    await h.dispose();
  });

  group('시트 버튼은 고정(가로 폰 780×360, 글자 1.3배)', () {
    Future<AppHarness> open(WidgetTester t) async {
      final h = await AppHarness.launch(t, size: const Size(780, 360));
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await AppHarness.settle(t);
      return h;
    }

    Future<void> expectOnScreen(WidgetTester t, String label) async {
      await AppHarness.settle(t);
      final f = find.text(label).last;
      expect(f, findsOneWidget);
      expect(t.getRect(f).bottom, lessThanOrEqualTo(360), reason: label);
      expect(t.getRect(f).top, greaterThanOrEqualTo(0), reason: label);
    }

    BuildContext ctxOf(WidgetTester t) =>
        t.element(find.byType(Scaffold).first);

    testWidgets('도움말 닫기', (t) async {
      final h = await open(t);
      showScreenHelpSheet(ctxOf(t), 'analysis');
      await expectOnScreen(t, '닫기');
      await h.dispose();
    });

    testWidgets('대상 고르기 확정', (t) async {
      final h = await open(t);
      showNodePickerSheet(ctxOf(t), start: 'math');
      await expectOnScreen(t, '이 노드로 재기');
      await h.dispose();
    });

    testWidgets('보기 만들기 저장', (t) async {
      final h = await open(t);
      h.n.selectMainTab(.analysis);
      h.n.setAnalysisSubTab(.views);
      await AppHarness.settle(t);
      final chip = find.widgetWithText(ActionChip, '보기 만들기');
      await t.ensureVisible(chip);
      await t.tap(chip);
      await expectOnScreen(t, '저장');
      await h.dispose();
    });

    testWidgets('기록 고치기 저장', (t) async {
      final h = await open(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(.log);
      await AppHarness.settle(t);
      final row = find.ancestor(
        of: find.byWidgetPredicate(
          (w) => w is Container && w.constraints?.minHeight == 58,
        ),
        matching: find.byType(InkWell),
      );
      await t.ensureVisible(row.first);
      await t.tap(row.first, warnIfMissed: false);
      await expectOnScreen(t, '저장');
      await h.dispose();
    });
  });

  group('안전 영역: 본문은 끝까지, 누르는 요소만 인셋을 피함', () {
    Future<void> withNotch(WidgetTester t, Widget page) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(left: 44, right: 44, bottom: 21);
      t.view.viewPadding = const FakeViewPadding(
        left: 44,
        right: 44,
        bottom: 21,
      );
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: AppHarness.offlineServer,
          child: MaterialApp(home: page),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
    }

    /// [bottom]: 스크롤 본문 아래 끝(아래에 고정한 버튼 줄이 있으면 그 위)
    void expectEdgeToEdge(WidgetTester t, {double bottom = 390}) {
      final scroll = find.byType(Scrollable).first;
      final r = t.getRect(scroll);
      expect(
        (r.left, r.right, r.bottom),
        (0.0, 844.0, bottom),
        reason: '스크롤 본문은 좌우·아래 화면 끝까지(인셋은 안쪽 여백으로)',
      );
      for (final f in find.byType(TextField).evaluate()) {
        final fr = t.getRect(find.byWidget(f.widget));
        expect(fr.left, greaterThanOrEqualTo(44), reason: '입력칸은 왼쪽 인셋 밖');
        expect(fr.right, lessThanOrEqualTo(800), reason: '입력칸은 오른쪽 인셋 밖');
      }
    }

    testWidgets('입력 화면(계획 입력)', (t) async {
      await withNotch(t, Scaffold(body: debugPlannerInputScreen('plan')));
      // 버튼 줄은 아래에 고정(issues_1208 U-1): 화면 끝까지 그리고, 버튼은
      // 아래·오른쪽 인셋 밖
      final bar = t.getRect(find.byKey(const ValueKey('input_buttons')));
      expect((bar.left, bar.right, bar.bottom), (0.0, 844.0, 390.0));
      expectEdgeToEdge(t, bottom: bar.top);
      final save = t.getRect(find.text('저장'));
      expect(save.right, lessThanOrEqualTo(800), reason: '저장 버튼은 오른쪽 인셋 밖');
      expect(
        save.bottom,
        lessThanOrEqualTo(390 - 21),
        reason: '저장 버튼은 아래 인셋 밖',
      );
    });

    testWidgets('로그인 화면', (t) async {
      await withNotch(t, const LoginPage());
      expectEdgeToEdge(t);
    });
  });

  testWidgets('측정 결과 창 버튼은 아래 인셋(홈 표시줄) 밖', (t) async {
    t.view.padding = const FakeViewPadding(bottom: 40);
    t.view.viewPadding = const FakeViewPadding(bottom: 40);
    addTearDown(t.view.reset);
    final h = await AppHarness.launch(t, size: const Size(1024, 420));
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(.stopwatch);
    h.n.startOrTogglePauseTimer();
    h.jumpWallClock(30 * 60 * 1000);
    h.n.refreshClock();
    h.n.stopActiveTimer();
    await AppHarness.settle(t);
    final buttons = t.getRect(
      find.byKey(const ValueKey('stop_result_buttons')),
    );
    expect(buttons.bottom, lessThanOrEqualTo(420 - 40));
    await h.dispose();
  });

  testWidgets('전체 메뉴의 하위 항목: 지금 화면은 프라임 배경 + 흰 글자', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 800));
    h.n.navigateTo(mainTab: .planner, plannerSub: PlannerSubTab.values.last);
    await AppHarness.settle(t);
    await t.tap(find.byTooltip('전체 메뉴'));
    await AppHarness.settle(t);
    final c = t.element(find.byType(Scaffold).first).colors;
    final sel = PlannerSubTab.values.last.label;
    final other = PlannerSubTab.values.first.label;
    Text textOf(String l) => t.widget<Text>(find.text(l).last);
    // 좌측 내비와 같은 하위 줄(issues_1208 Q): 선택 표시는 글자를 감싼 알약
    Color? boxOf(String l) =>
        t.widget<Material>(find.byKey(ValueKey('sub_row_pill_$l')).last).color;
    expect(textOf(sel).style?.color, c.onPri);
    expect(boxOf(sel), c.pri);
    expect(textOf(other).style?.color, isNot(c.onPri));
    expect(boxOf(other), isNot(c.pri));
    await h.dispose();
  });

  group("그래프 '최근 30일 활동'(결정 9: 30일 공부 시간으로 색 진하기)", () {
    testWidgets('노드 시간은 아래 노드 기록까지 더하고, 30일 밖은 뺌', (t) async {
      final h = await AppHarness.launch(t);
      final st = h.st;
      final from = st.todayIndex - 29;
      final by = minutesRolledUp(st, from, st.todayIndex);
      for (final l in st.lanes) {
        var want = 0.0;
        for (final e in studyEntries(st, from, st.todayIndex)) {
          if (e.minutes == null || e.nodeId == null) continue;
          if (st.tree.ancestors(e.nodeId).any((n) => n.id == l.id) ||
              e.nodeId == l.id) {
            want += e.minutes!;
          }
        }
        expect(by[l.id] ?? 0, want, reason: l.path);
      }
      expect(by.values.any((v) => v > 0), isTrue, reason: '예시 데이터에 30일 기록이 있음');
      await h.dispose();
    });

    testWidgets('칩을 고르면 가장 많이 한 노드가 가장 진하고, 상세에 30일 시간', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      h.n.selectMainTab(.analysis);
      h.n.setAnalysisSubTab(.graph);
      await AppHarness.settle(t);
      await t.tap(find.text('최근 30일 활동'));
      await AppHarness.settle(t);
      final st = h.st;
      final by = minutesRolledUp(st, st.todayIndex - 29, st.todayIndex);
      final lanes = st.lanes.where((l) => !l.isHidden).toList()
        ..sort((a, b) => (by[b.id] ?? 0).compareTo(by[a.id] ?? 0));
      final top = lanes.first;
      double alphaOf(String id) {
        final box = t.widget<Container>(find.byKey(ValueKey('graph_node_$id')));
        return (box.decoration! as BoxDecoration).color!.a;
      }

      expect(alphaOf(top.id), closeTo(0.7, 0.01));
      final idle = lanes.where((l) => (by[l.id] ?? 0) == 0);
      for (final l in idle) {
        expect(alphaOf(l.id), closeTo(0.2, 0.01), reason: l.path);
      }
      await t.tap(find.byKey(ValueKey('graph_node_${top.id}')));
      await AppHarness.settle(t);
      expect(
        find.textContaining(
          '최근 30일: ${StudyDateUtils.formatDurationMinutes(by[top.id]!)}',
        ),
        findsOneWidget,
      );
      await h.dispose();
    });
  });
}
