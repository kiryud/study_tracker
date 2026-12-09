// issues_1208b AZ: 12/9 결정 모음.
// AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로.
// AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]).
// AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트).
// AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림.
// AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각.
// AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_entries.dart';
import 'package:study_tracker/models/calendar_marks.dart';

import 'helpers/app_harness.dart';

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
];

Future<AppHarness> _launch(WidgetTester t, Size size, double s) async {
  t.platformDispatcher.textScaleFactorTestValue = s;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  return AppHarness.launch(t, size: size);
}

Future<void> _planner(AppHarness h, WidgetTester t, CalendarViewMode m) async {
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(m);
  await AppHarness.settle(t);
}

AppColors _c(WidgetTester t) => t.element(find.byType(Scaffold).first).colors;

void main() {
  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()} s=$s';

      testWidgets('AZ-1 ∞ 고른 날: 프라임 바탕 + 흰 글자, 굵게 안 함 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        await _planner(h, t, .infinite);
        final day = h.st.todayIndex + 1;
        final cell = find.byKey(ValueKey('inf_day_$day'));
        await t.ensureVisible(cell);
        await t.tap(cell, warnIfMissed: false);
        await AppHarness.settle(t);
        expect(h.st.selectedDayIndex, day);
        final c = _c(t);
        final box = t.widget<Container>(
          find.descendant(of: cell, matching: find.byType(Container)).first,
        );
        expect((box.decoration! as BoxDecoration).color, c.pri);
        final text = t.widget<Text>(
          find.descendant(of: cell, matching: find.byType(Text)).first,
        );
        expect(text.style!.color, c.onPri);
        expect(text.style!.fontWeight, FontWeight.w400);
        // 오늘 원은 그대로 있다
        expect(
          find.byKey(ValueKey('inf_today_ring_${h.st.todayIndex}')),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await h.dispose();
      });

      testWidgets('AZ-2 월 보기 날짜 → 작은 창, [일 보기]로 일 보기 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        await _planner(h, t, .month);
        final day = h.st.todayIndex;
        final cell = find.byKey(ValueKey('month_day_$day'));
        await t.ensureVisible(cell);
        await AppHarness.settle(t);
        // 날짜 숫자 자리(칸 왼쪽 위)를 누른다
        await t.tapAt(t.getTopLeft(cell) + const Offset(6, 6));
        await AppHarness.settle(t);
        // 바로 일 보기로 가지 않고 작은 창
        expect(h.st.calendarViewMode, CalendarViewMode.month);
        final peek = find.byKey(const ValueKey('day_peek'));
        expect(peek, findsOneWidget);
        // 그날 계획·기록·날짜 항목 수만큼 한 줄씩
        final entries = calendarEntriesOn(h.st, day, h.st.calendarShow);
        final n = entries.length + h.st.dateItemsOn(day).length;
        expect(n, greaterThan(0), reason: '예시 데이터의 오늘에 항목이 있음');
        for (var i = 0; i < n; i++) {
          final row = find.byKey(ValueKey('day_peek_row_$i'));
          expect(row, findsOneWidget);
          final text = t.widget<Text>(
            find.descendant(of: row, matching: find.byType(Text)),
          );
          expect(text.maxLines, 1);
          expect(text.overflow, TextOverflow.ellipsis);
        }
        // 창은 누른 칸 바로 아래나 위, 화면 안
        final r = t.getRect(peek);
        final cr = t.getRect(cell);
        expect(
          (r.top - cr.bottom).abs() < 8 || (cr.top - r.bottom).abs() < 8,
          isTrue,
          reason: '칸 $cr 옆이 아님: $r',
        );
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(size.width));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(size.height));
        expect(t.takeException(), isNull);
        // [일 보기]는 창 안에 늘 보인다(목록만 스크롤)
        final open = find.byKey(const ValueKey('day_peek_open'));
        final o = t.getRect(open);
        expect(r.contains(o.center), isTrue);
        await t.tap(open);
        await AppHarness.settle(t);
        expect(peek, findsNothing);
        expect(h.st.calendarViewMode, CalendarViewMode.day);
        expect(h.st.calendarCursorDay, day);
        await h.dispose();
      });

      testWidgets('AZ-2 연 보기 날짜 → 작은 창, 창 밖을 누르면 닫힘 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        await _planner(h, t, .year);
        // 맨 위 달(1월 1일): 연 보기 격자는 보이는 달만 그린다
        final year = StudyDateUtils.dateFromDayIndex(
          h.st.calendarCursorDay,
        ).year;
        final day = StudyDateUtils.dayIndexFromDate(DateTime.utc(year, 1, 1));
        final cell = find.byKey(ValueKey('year_day_$day'));
        await t.ensureVisible(cell);
        await t.tap(cell, warnIfMissed: false);
        await AppHarness.settle(t);
        expect(h.st.calendarViewMode, CalendarViewMode.year);
        final peek = find.byKey(const ValueKey('day_peek'));
        expect(peek, findsOneWidget);
        expect(t.takeException(), isNull);
        // 창 밖(창과 겹치지 않는 구석)을 누르면 닫히고 보기는 그대로
        final r = t.getRect(peek);
        final outside = r.top > size.height / 2
            ? const Offset(4, 4)
            : Offset(4, size.height - 4);
        await t.tapAt(outside);
        await AppHarness.settle(t);
        expect(peek, findsNothing);
        expect(h.st.calendarViewMode, CalendarViewMode.year);
        await h.dispose();
      });

      testWidgets('AZ-8 측정 방식: 지금 정하는 것 상자 없음, 설명 문장은 있음 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        appRouter.go(AppPage.onboarding.path);
        await AppHarness.settle(t);
        final next = find.byKey(const ValueKey('onb_next'));
        String now() =>
            t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
        for (var i = 0; i < 20 && now() != '측정 방식'; i++) {
          await t.ensureVisible(next);
          await t.tap(next);
          await AppHarness.settle(t);
        }
        expect(now(), '측정 방식');
        expect(find.byKey(const ValueKey('onb_purpose')), findsNothing);
        expect(find.text('지금 정하는 것'), findsNothing);
        expect(find.byKey(const ValueKey('onb_measure_help')), findsOneWidget);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }

  testWidgets('AZ-7·AZ-6 설정: 반 칸 모양 이름, 기본 모드 고르기', (t) async {
    // 폭·배율별 overflow는 layout_overflow_test '페이지/설정'(실제 글꼴)이 본다
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    appRouter.go(AppPage.settings.path);
    await AppHarness.settle(t);
    for (final name in ['3칸', '세로', '대각']) {
      final f = find.text(name);
      await t.ensureVisible(f.first);
      expect(f, findsWidgets, reason: name);
    }
    expect(find.text('6칸 세로'), findsNothing);
    final select = find.byKey(const ValueKey('settings_start_mode'));
    await t.ensureVisible(select);
    await AppHarness.settle(t);
    expect(
      find.descendant(of: select, matching: find.text('포모도로')),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('AZ-6 기본 모드: 카운트업으로 두면 다시 켤 때 스톱워치 칸', (t) async {
    var h = await AppHarness.launch(t);
    expect(h.st.trackerStartMode, TrackerStartMode.pomodoro);
    h.n.updateTimerSettings(startMode: .countup);
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(.pomo);
    await AppHarness.settle(t);
    h = await h.relaunch();
    expect(h.st.trackerStartMode, TrackerStartMode.countup);
    expect(h.st.trackerSubTab, TrackerSubTab.stopwatch);
    h.n.updateTimerSettings(startMode: .countdown);
    await AppHarness.settle(t);
    h = await h.relaunch();
    expect(h.st.trackerSubTab, TrackerSubTab.pomo);
    expect(h.st.pomoView, PomoView.countdown);
    await h.dispose();
  });

  test('AZ-3 날짜 항목에는 시각 종류가 없다(저장 형식: days·repeat만)', () {
    expect(
      () => DateItemWhen.fromJson({'kind': 'timed', 'startMs': 0, 'endMs': 1}),
      throwsFormatException,
    );
  });
}
