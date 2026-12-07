// 감사(spec/audit_gemini_1207.md) 6단계: CLAUDE.md 규칙 위반(하드코딩 등) 재현 테스트
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/occupancy.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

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
      h.n.setPlannerSubTab(.calendar);
      h.n.setCalendarViewMode(.day);
      h.n.setCalendarCursorDay(today);
      await AppHarness.settle(t);
      expect(find.text('잠'), findsNothing);
      expect(find.text('통학'), findsNothing);
      expect(find.text('수업'), findsWidgets);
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
    h.n.setPlannerSubTab(.calendar);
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
                  x.day >= from &&
                  x.day <= from + 6 &&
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
    expect(turned, lessThan(upright), reason: '돌린 칸의 높이(390)가 짧은 변');
    expect(turned, lessThanOrEqualTo(390 - 2 * 24));
    await h.dispose();
  });
}
