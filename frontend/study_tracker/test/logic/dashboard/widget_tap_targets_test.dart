// 기능: '오늘 공부 시간'·'확인 필요'를 누르면 가는 곳
// 근거: spec/decisions.md:76
// 옮기기 전: test/dashboard_tap_au_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AU: '오늘 공부 시간'은 트래커 기록의 오늘(하루 시작 시각 기준)
// 목록으로, '확인 필요'는 확인 필요 목록(특이사항 목록)으로 바로 간다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/day_window.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

extension on AppStateNotifier {
  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  void setForTest(AppState s) => state = s;
}

Finder _card(String id) => find.byKey(ValueKey('dash_card_$id'));

Future<AppHarness> _dash(WidgetTester t, List<String> ids) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  h.n.setDashboardWidgets(ids);
  h.n.selectMainTab(.dash);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('오늘 공부 시간 → 트래커 기록, 오늘 묶음이 맨 위', (t) async {
    final h = await _dash(t, const ['study']);
    final st = h.st;
    // 오늘 측정 하나(하루 시작 직후, 시작 시각 기준이면 오늘)
    final start = DayWindow.of(st, st.todayIndex).fromMs + 30 * 60000;
    h.n.setForTest(
      st.copyWith(
        trackerLogs: [
          ...st.trackerLogs,
          TrackerLogEntry(
            id: 'au_today',
            startMs: start,
            endMs: start + 20 * 60000,
          ),
        ],
      ),
    );
    await AppHarness.settle(t);
    // 기록 칸을 오래된 순·노드별 합계로 바꿔 두고 대시보드로
    h.n.navigateTo(mainTab: .tracker, trackerSub: .log);
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('log_sort')));
    await AppHarness.settle(t);
    await t.tap(
      find.descendant(
        of: find.byType(MenuItemButton),
        matching: find.text('오래된 순'),
      ),
    );
    await AppHarness.settle(t);
    await t.tap(find.text('노드별 합계'));
    await AppHarness.settle(t);
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);

    await t.tap(_card('study'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.tracker);
    expect(h.st.trackerSubTab, TrackerSubTab.log);
    expect(h.st.trackerLogFocusDay, isNull, reason: '받은 요청은 비움');
    // 첫 묶음 머리 줄이 오늘
    final today = find.text(StudyDateUtils.formatMonthDayWeek(st.todayIndex));
    expect(today, findsOneWidget);
    expect(find.byKey(const ValueKey('log_au_today')), findsOneWidget);
    final listTop = t.getRect(find.byType(ListView).first).top;
    expect(t.getRect(today).top - listTop, lessThan(40));
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('하루 시작 시각 앞의 새벽 기록은 전날 묶음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    final st = h.st;
    // 오늘 창 시작 30분 전 = 전날
    final early = DayWindow.of(st, st.todayIndex).fromMs - 30 * 60000;
    expect(st.dayOf(early), st.todayIndex - 1);
    h.n.setForTest(
      st.copyWith(
        trackerLogs: [
          TrackerLogEntry(
            id: 'au_early',
            startMs: early,
            endMs: early + 10 * 60000,
          ),
        ],
      ),
    );
    h.n.navigateTo(mainTab: .tracker, trackerSub: .log);
    await AppHarness.settle(t);
    expect(
      find.text(StudyDateUtils.formatMonthDayWeek(st.todayIndex - 1)),
      findsOneWidget,
    );
    expect(
      find.text(StudyDateUtils.formatMonthDayWeek(st.todayIndex)),
      findsNothing,
    );
    await h.dispose();
  });

  testWidgets('확인 필요 → 확인 필요 목록(특이사항 목록의 처리할 것)', (t) async {
    final h = await _dash(t, const ['check']);
    expect(h.st.checks.where((c) => c.isOpen), isNotEmpty, reason: '예시 데이터');
    await t.tap(_card('check'));
    await AppHarness.settle(t);
    final open = h.st.checks.where((c) => c.isOpen).length;
    expect(find.text('처리할 것 $open'), findsOneWidget);
    expect(h.st.mainTab, MainNavTab.dash, reason: '플래너 첫 화면으로 가지 않음');
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
