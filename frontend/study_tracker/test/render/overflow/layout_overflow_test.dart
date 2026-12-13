// 기능: 화면별 overflow·두 줄 글자 검사
// 근거: CLAUDE.md:25, CLAUDE.md:23, CLAUDE.md:45, CLAUDE.md:60
// 옮기기 전: test/layout_overflow_test.dart
//
// 옮기기 전 머리말:
// 반응형·글자 배율 overflow 검사 (spec/rework_plan.md 1장)
//
// 폭 320 / 600 / 840 / 1280 × 글자 배율 1.0 / 1.3 에서 각 화면을 띄우고
// RenderFlex overflow 등 레이아웃 오류가 하나도 나지 않는지 본다.
// 또 허용 구역(AllowWrap) 밖에서 두 줄 이상으로 그려진 글자가 없는지 본다.
// 글자 폭은 번들한 Noto Sans KR을 FontLoader로 불러와 실제 글꼴로 잰다.
//
// 아직 못 고친 화면은 [knownFailures]에 남겨 두고 skip 한다(다음 단계에서 처리).
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/dashboard/dashboard_page.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/calendar_marks.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/ui/pages/planner/views/calendar_card.dart';
import 'package:study_tracker/ui/pages/planner/planner_page.dart';
import 'package:study_tracker/ui/pages/reminder/reminder_page.dart';
import 'package:study_tracker/ui/pages/planner/views/node_period_card.dart';
import 'package:study_tracker/ui/pages/tracker/tracker_page.dart';
import 'package:study_tracker/ui/widget/common/allow_wrap.dart';
import 'package:study_tracker/ui/widget/common/app_shell_scaffold.dart';
import 'package:study_tracker/ui/widget/common/help_sheet.dart';
import 'package:study_tracker/ui/widget/common/node_picker_sheet.dart';
import '../../flutter_test_config.dart';

const widths = [320.0, 600.0, 840.0, 1280.0];
const textScales = [1.0, 1.3];
const viewHeight = 800.0;

/// 가로로 눕힌 폰(폭×높이). 타이머처럼 높이에 맞춰 배치를 바꾸는 화면과,
/// 왼쪽 서랍이 좁아지는(heightCompact) 페이지마다 하나씩 돈다.
const landscapeSizes = [Size(844, 390), Size(780, 360), Size(740, 360)];
const landscapeScenarios = [
  '트래커/포모도로',
  '트래커/카운트다운',
  '트래커/스톱워치',
  '트래커/스톱워치 구간',
  '대시보드',
  '대시보드/모든 위젯',
  '입력/셸 안 계획',
  '입력/리마인더 routine',
  '트래커/기록',
  '트래커/기록 노드별 합계',
  '트래커/시험',
  '트래커/시험 진행 중',
  '트래커/시험 원 보기 랩',
  '트래커/전체화면',
  '트래커/측정 결과 시트',
  '트래커/시험 결과 창',
  '플래너/월',
  '리마인더/전체',
  '분석/기본 보기',
];

/// 시트: 가로 폰 두 크기와 좁은 세로 폰에서도 본다
const sheetSizes = [Size(780, 360), Size(844, 390), Size(320, 640)];
const sheetScenarios = [
  '온보딩/다음 1',
  '온보딩/다음 2',
  '온보딩/다음 3',
  '온보딩/다음 4',
  '온보딩/다음 5',
  '온보딩/다음 6',
  '온보딩/다음 7',
  '온보딩/다음 8',
  '온보딩/다음 9',
  '온보딩/다음 10',
  '온보딩/첫 영역 하위 노드',
  '온보딩/하위 노드 색 창',
  '온보딩/측정 방식 시험',
  '영역 관리/타이머 창',
  '플래너/∞ 특이사항 주 목록',
  '템플릿/D-day 창',
  '템플릿/날짜 항목 창',
  '템플릿/날짜 항목 시각 창',
  '트래커/숫자 표시 시트',
  '트래커/포모도로 색 시트',
  '리마인더/투두 기한 시트',
  '트래커/기록 고치기 시트',
  '입력/기록',
  '입력/계획 일정식',
];

/// 이 폭들에서도 본다(구간 경계 근처에서 직접 분기하던 화면)
const extraWidths = {
  '페이지/설정': [360.0, 375.0, 395.0],
};

/// 아직 못 고친 조합. 키: '<시나리오> w=<폭> s=<배율>'. 값: 남은 오류 요약.
const Map<String, String> knownFailures = {};

/// 화면이 제대로 떴는지 확인할 글자. 시나리오 준비가 조용히 실패하는 것을 막는다.
const Map<String, String> screenMarkers = {
  '대시보드': '오늘 공부 시간',
  '트래커/측정 결과 시트': '등록 없이 넘기기',
  '트래커/시험 결과 창': '시험 결과',
  '트래커/기록 노드별 합계': '많은 순',
  '트래커/측정 결과 계층별 시간': '계층별 시간',
  '트래커/기록 세션 묶음': '구간 2개',
  '시트/재는 대상 옮기기': '여기로 넘어가기',
  '플래너/∞': '∞',
  '분석/기본 보기': '공부 시간',
  '입력/계획': '계획 입력',
  '입력/기록': '기록 입력',
  '입력/계획 일정식': '계획 입력',
  '입력/사유': '사유 기록',
  '입력/기간 템플릿': '기간 템플릿 추가',
  '입력/리마인더 routine': '루틴 만들기',
  '입력/리마인더 review': '복습 등록',
  '입력/리마인더 todo': '투두 추가',
  '입력/시험 템플릿': '시험 템플릿 만들기',
  '시트/대상 고르기': '측정 대상 고르기',
  '페이지/알림': '처리할 것',
  '페이지/알림 비어 있음': '알림이 없어요.',
  '페이지/설정': '∞ 보기 반 칸 모양',
  '페이지/플래너 디자인 설정': '대체공휴일',
  '템플릿/날짜 항목·D-day': 'D-day 추가',
  '템플릿/D-day 창': 'D-day 고치기',
  '플래너/∞ 특이사항 주 목록': '닫기',
  '템플릿/날짜 항목 창': '날짜 항목 고치기',
  '템플릿/날짜 항목 시각 창': '날짜 항목 고치기',
  '설정/분 숫자 입력': '집중 시간',
  '설정/미루기 숫자 입력': '미루거나 놓친 복습을 미루는 간격',
  '설정/리마인더 간격 없음': '복습 알림이 작동하지 않아요',
  '설정/새 색 쌍 창': '서브 (휴식) HEX',
  '설정/직접 만든 색 쌍': '아주 긴 이름의 나만의 색 쌍',
  '트래커/포모도로 색 시트': '포모도로 색',
  '설정/문구 고쳐 저장 대기': '동기부여 문구',
  '나에게 맞추기/설정에서 진입': '이전',
  '온보딩/다음 4': '화면 테마',
  '온보딩/다음 5': '한 주와 하루의 경계',
  '온보딩/다음 6': '첫 영역 만들기',
  '온보딩/다음 7': '측정 방식',
  '온보딩/다음 8': '포모도로',
  '온보딩/다음 9': '복습 간격',
  '온보딩/다음 10': '공부하는 이유',
  '온보딩/첫 영역 하위 노드': '첫 영역 만들기',
  '온보딩/하위 노드 색 창': '닫기',
  '플래너/월 날짜 작은 창': '일 보기',
  '리마인더/복습 일일': '일일 복습',
  '리마인더/복습 주간': '주간 복습',
  '온보딩/측정 방식 시험': '측정 방식',
  '영역 관리/타이머 창': '휴식 시간',
  '분석/보기 만들기 시트': '보기 만들기',
  '트래커/기록 고치기 시트': '기록 고치기',
  '트래커/숫자 표시 시트': '숫자 표시',
  '리마인더/루틴 수량 시트': ' 수량',
  '리마인더/투두 기한 시트': '기한 정하기',
  '플래너/시간 블록 상세 시트': '·',
  '플래너/이월 묻기 창': '밀린 계획 이월',
  '대시보드/빠른 등록 시트': '영역이나 계획 붙이기',
  '영역 관리/노드 삭제 창': '대신 만료하기',
  '영역 관리/기간 카드 물려받음': '28학년도 수능의 기간',
  '영역 관리/기간 카드 자기 기간': '상위 기간 따르기',
  '기간 카드/하위 밖 경고': '이 기간 밖에 있어요',
  '기간 카드/무기한': '무기한',
  '기간 카드/상위 넘김 창': '상위 기간을 넘어요',
};

typedef Setup = Future<void> Function(WidgetTester t, AppStateNotifier n);

class Scenario {
  const Scenario(this.name, this.setup, {this.standalone});

  final String name;

  /// 앱 전체(StudyTrackerApp)를 띄운 뒤 실행할 준비 동작.
  final Setup setup;

  /// 앱 셸 없이 단독으로 띄울 화면(입력 화면 등). 있으면 [setup]은 그 뒤에 실행.
  final Widget Function()? standalone;
}

Future<void> _noop(WidgetTester t, AppStateNotifier n) async {}

extension on AppStateNotifier {
  /// 실제 시계를 [m]분 뒤로 옮기고 앱 시계를 맞춘다(앱은 실제 시계만 읽음)
  void advance(int m) {
    final next = AppClock.nowMs() + m * 60000;
    AppClock.nowMs = () => next;
    refreshClock();
  }

  /// 예시 대상(개념 학습)에서 재다가 기출 풀이로 옮긴 측정
  void measureTwoNodes() {
    startOrTogglePauseTimer();
    advance(25);
    moveActiveTarget(const TrackerTarget(nodeId: 'mathp'));
    advance(95);
  }
}

Setup _tab(MainNavTab tab, [void Function(AppStateNotifier n)? more]) =>
    (t, n) async {
      n.selectMainTab(tab);
      more?.call(n);
    };

Setup _route(AppPage page) =>
    (t, n) async => appRouter.go(page.path);

Setup _calendar(CalendarViewMode mode) => _tab(.planner, (n) {
  n.setPlannerSubTab(.planner);
  n.setCalendarViewMode(mode);
});

/// 오늘 둘레에 보이는 긴 이름의 D-day·날짜 항목(L-4, AT-2)
void _addMarks(AppStateNotifier n) {
  final today = n.state.todayIndex;
  final day = StudyDateUtils.dateFromDayIndex(today).day;
  n.saveDDay(
    DDay(id: 'ov_dd', name: '아주 긴 이름의 디데이 기준일 표시가 넘치는지 보기', baseDay: today + 3),
  );
  n.saveDateItem(
    DateItem(
      id: 'ov_ev',
      name: '아주 긴 이름의 반복 날짜 항목 표시가 칸을 넘치는지 보기',
      colorHex: '#2F63D8',
      when: Repeating(
        RepeatRule(
          repeat: .everyN,
          step: 2,
          startMonth: 1,
          day: day > 28 ? 28 : day,
        ),
        1,
      ),
    ),
  );
  n.saveDateItem(
    DateItem(
      id: 'ov_ev2',
      name: '매월 마지막 날',
      colorHex: '#43A047',
      when: Repeating(RepeatRule(repeat: .monthly, day: 0, fromEnd: true), 1),
    ),
  );
  n.saveDateItem(
    DateItem(
      id: 'ov_days',
      name: '아주 긴 이름의 여러 날 이벤트가 칸을 넘치는지 보기',
      colorHex: '#CF4A3F',
      when: OnceDays(today - 1, today + 2),
    ),
  );
  // 오늘은 날짜 항목 네 개 이상(점 2 + '+', AT-3)
  for (final k in [1, 2]) {
    n.saveDateItem(
      DateItem(
        id: 'ov_more$k',
        name: '아주 긴 이름의 하루 항목 $k이 특이사항 목록에서 넘치는지 보기',
        colorHex: '#00897B',
        when: OnceDays(today, today),
      ),
    );
  }
  n.saveDateItem(
    DateItem(
      id: 'ov_tm',
      name: '여러 날 일정',
      colorHex: '#5E35B1',
      when: OnceDays(today, today + 2),
    ),
  );
}

Setup _calendarMarks(CalendarViewMode mode) => (t, n) async {
  _addMarks(n);
  await _calendar(mode)(t, n);
};

Setup _templateDialog(String row) => (t, n) async {
  _addMarks(n);
  n.selectMainTab(.planner);
  n.setPlannerSubTab(.templates);
  await _settle(t);
  final f = find.byKey(ValueKey(row));
  await t.scrollUntilVisible(
    f,
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('templates_list')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  // 떠 있는 추가 버튼에 가리지 않게 가운데로
  await Scrollable.ensureVisible(t.element(f), alignment: 0.5);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
};

BuildContext _homeContext(WidgetTester t) => t.element(find.byType(HomePage));

const longQuote =
    '멈추지 않고 이어 가면 된다. 오늘 한 시간이 내일의 나를 만든다.\n'
    '계획이 틀어져도 기록은 남는다. 이유가 있었다는 걸 확인하면 된다.\n'
    '숫자는 그대로 두고 옆에 사유를 단다. 앱은 판단하지 않는다.';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 영역 관리 그래프에서 '개념 학습'(mathc → 트리 math) 칸을 눌러 상세를 연다.
Future<void> _openMathDetail(WidgetTester t, AppStateNotifier n) async {
  n.selectMainTab(.planner);
  n.setPlannerSubTab(.areas);
  await _settle(t);
  await _tapVisible(t, find.text('개념 학습').first);
}

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f, warnIfMissed: false);
}

/// 설정 화면에서 [label] 줄의 값(숫자)을 눌러 숫자 입력 창을 연다.
/// 숫자 휠 가운데를 눌러 숫자 입력칸을 연다(issues_1208b AS)
Future<void> _openNumberEdit(WidgetTester t, String fieldKey) async {
  final field = find.descendant(
    of: find.byKey(ValueKey(fieldKey)),
    matching: find.byType(TextField),
  );
  await t.ensureVisible(field);
  await _settle(t);
  await t.tap(field);
}

final scenarios = <Scenario>[
  // ── 메인 탭과 하위 보기 ──
  Scenario('대시보드', _tab(.dash)),
  Scenario(
    '트래커/포모도로',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.pomo);
      n.setPomoView(.dial);
    }),
  ),
  Scenario(
    '트래커/카운트다운',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.pomo);
      n.setPomoView(.countdown);
    }),
  ),
  Scenario('트래커/스톱워치', _tab(.tracker, (n) => n.setTrackerSubTab(.stopwatch))),
  Scenario(
    '트래커/스톱워치 구간',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.stopwatch);
      n.startOrTogglePauseTimer();
      n.recordStopwatchLap();
      n.renameStopwatchLap(0, '아주 긴 이름의 구간: 수학 기출 3회차 오답 다시 풀고 해설 정리하기');
      n.recordStopwatchLap();
    }),
  ),
  Scenario(
    '트래커/스톱워치 결과 구간',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.stopwatch);
      n.startOrTogglePauseTimer();
      n.recordStopwatchLap();
      n.renameStopwatchLap(0, '아주 긴 이름의 구간: 수학 기출 3회차 오답 다시 풀고 해설 정리하기');
      n.stopActiveTimer();
    }),
  ),
  Scenario(
    '트래커/측정 결과 계층별 시간',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.stopwatch);
      n.measureTwoNodes();
      n.moveActiveTarget(const TrackerTarget(nodeId: 'chores'));
      n.advance(3);
      n.stopActiveTimer();
    }),
  ),
  Scenario(
    '트래커/기록 세션 묶음',
    _tab(.tracker, (n) {
      // 스톱워치: 포모도로 사이클이면 휴식이 구간을 더 나눔
      n.setTrackerSubTab(.stopwatch);
      n.measureTwoNodes();
      n.stopActiveTimer();
      n.finalizeStopResult(registerToPlanner: false);
      n.setTrackerSubTab(.log);
    }),
  ),
  Scenario('시트/재는 대상 옮기기', (t, n) async {
    n.selectMainTab(.tracker);
    n.startOrTogglePauseTimer();
    await t.pump();
    showNodePickerSheet(
      _homeContext(t),
      title: '재는 대상 옮기기',
      verb: '여기로 넘어가기',
      allowPlanLink: false,
      start: 'chores',
    );
  }),
  Scenario('트래커/시험', _tab(.tracker, (n) => n.setTrackerSubTab(.exam))),
  Scenario('트래커/기록', _tab(.tracker, (n) => n.setTrackerSubTab(.log))),
  Scenario('트래커/기록 노드별 합계', (t, n) async {
    n.selectMainTab(.tracker);
    n.setTrackerSubTab(.log);
    await t.pump();
    await t.tap(find.text('노드별 합계'));
  }),
  Scenario(
    '트래커/시험 진행 중',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.exam);
      final tpl = n.state.selectedExamTemplate;
      if (tpl != null) n.startExam(tpl);
    }),
  ),
  Scenario(
    '트래커/시험 원 보기 랩',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.exam);
      n.setExamView(.ring);
      final tpl = n.state.selectedExamTemplate;
      if (tpl == null) return;
      n.startExam(tpl);
      for (var i = 0; i < 12; i++) {
        n.recordExamLap();
      }
      n.renameExamLap(0, '아주 긴 이름의 랩: 독서 지문 세 개 끝내고 문학으로 넘어감');
    }),
  ),
  Scenario(
    '트래커/전체화면',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.pomo);
      n.startOrTogglePauseTimer();
      n.setTimerFullscreen(true);
    }),
  ),
  Scenario(
    '트래커/시험 결과 창',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.exam);
      final tpl = n.state.selectedExamTemplate;
      if (tpl != null) n.startExam(tpl);
      n.stopEntireExam();
    }),
  ),
  Scenario(
    '트래커/전체화면',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.pomo);
      n.setPomoView(.dial);
      n.setTimerFullscreen(true);
    }),
  ),
  Scenario(
    '트래커/측정 결과 시트',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.pomo);
      n.startOrTogglePauseTimer();
      n.stopActiveTimer();
    }),
  ),
  Scenario('플래너/∞', _calendar(.infinite)),
  Scenario('플래너/연', _calendar(.year)),
  Scenario('플래너/월', _calendar(.month)),
  // issues_1208b AZ-2: 월 보기 날짜를 누르면 그날 작은 창
  Scenario('플래너/월 날짜 작은 창', (t, n) async {
    await _calendar(.month)(t, n);
    await _settle(t);
    final cell = find.byKey(ValueKey('month_day_${n.state.todayIndex}'));
    await t.ensureVisible(cell);
    await _settle(t);
    await t.tapAt(t.getTopLeft(cell) + const Offset(6, 6));
    await _settle(t);
  }),
  Scenario('플래너/주', _calendar(.week)),
  Scenario('플래너/일', _calendar(.day)),
  Scenario('플래너/간트', _calendar(.gantt)),
  for (final u in [PlannerUnit.week, PlannerUnit.month, PlannerUnit.year])
    Scenario(
      '플래너/간트 ${u.label}',
      _tab(.planner, (n) {
        n.setPlannerSubTab(.planner);
        n.setPlannerView(.gantt);
        n.setPlannerUnit(u);
      }),
    ),
  Scenario('플래너/영역 관리', _tab(.planner, (n) => n.setPlannerSubTab(.areas))),
  Scenario('플래너/기간 템플릿', _tab(.planner, (n) => n.setPlannerSubTab(.templates))),
  for (final b in ReminderBranch.values)
    Scenario('리마인더/${b.label}', _tab(.reminder, (n) => n.setReminderBranch(b))),
  // issues_1208b AM2: 복습 칸 일일·주간(오늘 기록한 노드 목록과 체크)
  for (final k in [ReviewKind.daily, ReviewKind.weekly])
    Scenario('리마인더/복습 ${k.label}', (t, n) async {
      final st = n.state;
      for (final l in st.lanes.where((l) => st.isPickableNode(l.id)).take(3)) {
        n.addPlannerRecordFromInput(
          day: st.todayIndex,
          laneId: l.id,
          title: '기록',
        );
      }
      n.updateReminderSettings(weeklyReviewWeekday: st.todayIndex % 7);
      n.selectMainTab(.reminder);
      n.setReminderBranch(.review);
      n.setReminderReviewKind(k);
    }),
  Scenario('분석/기본 보기', _tab(.analysis, (n) => n.setAnalysisSubTab(.views))),
  Scenario('분석/그래프 뷰', _tab(.analysis, (n) => n.setAnalysisSubTab(.graph))),
  Scenario('분석/회고', _tab(.analysis, (n) => n.setAnalysisSubTab(.retro))),

  // ── 입력 화면 ──
  Scenario('입력/계획', _noop, standalone: () => debugPlannerInputScreen('plan')),
  // issues_1208 Y: 셸 안에서 연 입력 화면(앱 바 제목·하위 탭 숨김)
  Scenario('입력/셸 안 계획', (t, n) async {
    n.navigateTo(mainTab: .planner, plannerSub: .areas);
    await _settle(t);
    final st = n.state;
    n.requestPlanner(
      PlanInputRequest(st.lanes.firstWhere((l) => st.isPickableNode(l.id)).id),
    );
  }),
  // issues_1208b AJ: 영역·노드 고르기 펼친 목록(긴 경로는 …)
  Scenario('입력/계획 영역 펼침', (t, n) async {
    n.navigateTo(mainTab: .planner, plannerSub: .areas);
    await _settle(t);
    final st = n.state;
    n.requestPlanner(
      PlanInputRequest(st.lanes.firstWhere((l) => st.isPickableNode(l.id)).id),
    );
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('plan_lane')));
  }),
  Scenario('입력/기록', _noop, standalone: () => debugPlannerInputScreen('record')),
  Scenario(
    '입력/계획 일정식',
    _noop,
    standalone: () => debugPlannerInputScreen('plan', kind: '일정식'),
  ),
  Scenario('입력/사유', _noop, standalone: () => debugPlannerInputScreen('reason')),
  Scenario(
    '입력/기간 템플릿',
    _noop,
    standalone: () => debugPlannerInputScreen('template'),
  ),
  for (final b in ['routine', 'review', 'todo'])
    Scenario(
      '입력/리마인더 $b',
      _noop,
      standalone: () => debugReminderInputScreen(b),
    ),
  const Scenario('입력/시험 템플릿', _noop, standalone: debugCreateExamTemplateScreen),
  Scenario(
    '입력/회고',
    _tab(.analysis, (n) {
      n.setAnalysisSubTab(.retro);
      n.startRetroDraft(
        const RetroDocument(id: 'retro_test', date: 0, title: '', units: []),
      );
    }),
  ),

  // ── 바텀시트 ──
  Scenario('시트/대상 고르기', (t, n) async {
    n.selectMainTab(.tracker);
    await t.pump();
    showNodePickerSheet(_homeContext(t));
  }),
  for (final key in ['dash', 'timer', 'planner', 'reminder', 'analysis'])
    Scenario('시트/도움말 $key', (t, n) async {
      showScreenHelpSheet(_homeContext(t), key);
    }),

  // ── 설정 등 별도 페이지 ──
  Scenario('페이지/설정', _route(.settings)),
  Scenario('페이지/플래너 디자인 설정', _route(.plannerDesign)),
  Scenario('템플릿/날짜 항목·D-day', (t, n) async {
    _addMarks(n);
    n.selectMainTab(.planner);
    n.setPlannerSubTab(.templates);
    await _settle(t);
    // 날짜 항목·D-day 구역까지 내린다(목록 아래쪽)
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('dday_add')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('templates_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _settle(t);
  }),
  Scenario('템플릿/D-day 창', _templateDialog('dday_row_ov_dd')),
  Scenario('템플릿/날짜 항목 창', _templateDialog('item_row_ov_ev')),
  Scenario('템플릿/날짜 항목 시각 창', _templateDialog('item_row_ov_tm')),
  Scenario('플래너/∞ 날짜 항목·D-day', _calendarMarks(.infinite)),
  // AT-3: 특이사항 열 그 주 칸을 누르면 그 주 항목 목록
  Scenario('플래너/∞ 특이사항 주 목록', (t, n) async {
    await _calendarMarks(.infinite)(t, n);
    await _settle(t);
    final today = n.state.todayIndex;
    final cell = find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String> || !k.value.startsWith('inf_special_')) {
        return false;
      }
      final s = int.tryParse(k.value.substring('inf_special_'.length));
      return s != null && s <= today && today <= s + 6;
    });
    await t.tap(cell);
    await _settle(t);
  }),
  Scenario('플래너/연 날짜 항목·D-day', _calendarMarks(.year)),
  Scenario('플래너/월 날짜 항목·D-day', _calendarMarks(.month)),
  Scenario('플래너/주 날짜 항목·D-day', _calendarMarks(.week)),
  Scenario('플래너/일 날짜 항목·D-day', _calendarMarks(.day)),
  Scenario('플래너/간트 날짜 항목·D-day', _calendarMarks(.gantt)),
  Scenario('페이지/알림', (t, n) async {
    n.updateGeneralPlannerSettings(pushRoutine: true);
    appRouter.go(AppPage.notifications.path);
  }),
  Scenario('페이지/알림 비어 있음', (t, n) async {
    for (final ck in [...n.state.checks]) {
      n.markCheckDone(ck.id);
    }
    n.updateGeneralPlannerSettings(pushReview: false);
    appRouter.go(AppPage.notifications.path);
  }),
  Scenario('설정/분 숫자 입력', (t, n) async {
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    await _openNumberEdit(t, 'settings_focus_min');
  }),
  Scenario('설정/문구 고쳐 저장 대기', (t, n) async {
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    final field = find.widgetWithText(TextField, '동기부여 문구');
    await t.ensureVisible(field);
    await t.enterText(field, longQuote);
  }),
  Scenario('설정/미루기 숫자 입력', (t, n) async {
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    await _openNumberEdit(t, 'settings_miss_delay');
  }),
  Scenario('설정/리마인더 간격 없음', (t, n) async {
    n.updateReminderSettings(intervals: const []);
    appRouter.go(AppPage.settings.path);
  }),
  Scenario('설정/새 색 쌍 창', (t, n) async {
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    final plus = find.byTooltip('새 색 쌍');
    await t.ensureVisible(plus);
    await _settle(t);
    await t.tap(plus);
  }),
  Scenario('설정/직접 만든 색 쌍', (t, n) async {
    n.addPomoPair(
      name: '아주 긴 이름의 나만의 색 쌍',
      main: const Color(0xFF123456),
      sub: const Color(0xFFABCDEF),
    );
    appRouter.go(AppPage.settings.path);
  }),
  Scenario('트래커/포모도로 색 시트', (t, n) async {
    n.addPomoPair(
      name: '아주 긴 이름의 나만의 색 쌍',
      main: const Color(0xFF123456),
      sub: const Color(0xFFABCDEF),
    );
    n.selectMainTab(.tracker);
    n.setTrackerSubTab(.pomo);
    n.setPomoView(.dial);
    await _settle(t);
    await t.tap(find.byTooltip('포모도로 색 바꾸기'));
  }),
  // ── 시트·창 (지난 단계에서 빠진 것) ──
  Scenario('분석/보기 만들기 시트', (t, n) async {
    n.selectMainTab(.analysis);
    n.setAnalysisSubTab(.views);
    await _settle(t);
    await _tapVisible(t, find.widgetWithText(ActionChip, '보기 만들기'));
  }),
  Scenario('트래커/기록 고치기 시트', (t, n) async {
    n.selectMainTab(.tracker);
    n.setTrackerSubTab(.log);
    await _settle(t);
    // 기록 한 줄(최소 높이 58인 칸)을 누른다
    final row = find.ancestor(
      of: find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.minHeight == 58,
      ),
      matching: find.byType(InkWell),
    );
    await _tapVisible(t, row.first);
  }),
  Scenario('트래커/숫자 표시 시트', (t, n) async {
    n.selectMainTab(.tracker);
    n.setTrackerSubTab(.pomo);
    n.setPomoView(.countdown);
    await _settle(t);
    await _tapVisible(t, find.byTooltip('숫자 표시 바꾸기'));
  }),
  Scenario('리마인더/루틴 수량 시트', (t, n) async {
    n.selectMainTab(.reminder);
    n.setReminderBranch(.routine);
    await _settle(t);
    await _tapVisible(
      t,
      find
          .ancestor(
            of: find.textContaining(RegExp(r'^\d+/\d+')),
            matching: find.byType(OutlinedButton),
          )
          .first,
    );
  }),
  Scenario('리마인더/투두 기한 시트', (t, n) async {
    n.selectMainTab(.reminder);
    n.setReminderBranch(.todo);
    await _settle(t);
    await _tapVisible(
      t,
      find
          .ancestor(
            of: find.textContaining(RegExp(r'^기한 (정하기|바꾸기)$')),
            matching: find.byType(TextButton),
          )
          .first,
    );
  }),
  Scenario('플래너/시간 블록 상세 시트', (t, n) async {
    n.selectMainTab(.planner);
    n.setPlannerSubTab(.planner);
    n.setCalendarViewMode(.day);
    await _settle(t);
    // 기록 카드(계획 막대가 아닌 것)를 누르면 상세 시트
    final block = find.byWidgetPredicate((w) => w is CalendarCard && !w.isPlan);
    await _tapVisible(t, block.first);
  }),
  Scenario('플래너/이월 묻기 창', (t, n) async {
    n.selectMainTab(.planner);
    n.setPlannerSubTab(.planner);
    n.setCalendarViewMode(.infinite);
    while (n.cyclePlannerInputMode() != PlannerInputMode.planEdit) {}
    await _settle(t);
    final st = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider);
    // 덜 끝난 계획 하나를 사흘 전에 끝난 것으로 옮겨 "밀린 계획"을 만든다.
    // 좁은 화면에서도 보이도록 앞쪽 줄의 계획을 고른다.
    final laneOrder = [for (final l in st.lanes) l.id];
    final candidates =
        st.bars
            .where(
              (b) =>
                  b.done < b.total &&
                  b.endDay - b.startDay < 30 &&
                  st.isPickableNode(b.laneId),
            )
            .toList()
          ..sort(
            (a, b) => laneOrder
                .indexOf(a.laneId)
                .compareTo(laneOrder.indexOf(b.laneId)),
          );
    final pick = candidates.first;
    n.carryOverPlanBar(
      barId: pick.id,
      shiftDays: st.todayIndex - 3 - pick.endDay,
    );
    await _settle(t);
    final late = pick;
    final bar = find.ancestor(
      of: find.text(late.title),
      matching: find.byType(GestureDetector),
    );
    // 위로 스크롤하면 만료 전 날이 보여 만료된 노드 열이 다시 생길 수 있어
    // 열이 자리 잡은 뒤 한 번 더 맞춘다.
    for (var k = 0; k < 2; k++) {
      await t.ensureVisible(bar.first);
      await _settle(t);
    }
    // 막대가 화면 오른쪽에 걸쳐 있을 수 있어 화면 안에 보이는 부분을 누른다.
    final r = t.getRect(bar.first);
    final viewW = t.view.physicalSize.width / t.view.devicePixelRatio;
    await t.tapAt(Offset(math.min(r.center.dx, viewW - 6), r.top + 12));
  }),
  Scenario('대시보드/빠른 등록 시트', (t, n) async {
    n.selectMainTab(.dash);
    await _settle(t);
    // 미등록 기록을 한 번 골라 두고 다시 누르면 고르기 창
    final log = find.ancestor(
      of: find.textContaining(RegExp(r'^\d{1,2}:\d{2}')),
      matching: find.byType(InkWell),
    );
    await _tapVisible(t, log.first);
    await _tapVisible(t, log.first);
  }),
  // ── 1층 노드 기간 카드 (3장 1번) ──
  Scenario('영역 관리/노드 삭제 창', (t, n) async {
    n.selectMainTab(.planner);
    n.setPlannerSubTab(.areas);
    await _settle(t);
    await t.tap(find.text('구조 편집').first);
    await _settle(t);
    final st = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider);
    final root = st.tree.roots.firstWhere((r) => !r.isExpired);
    await t.tap(find.byKey(ValueKey('tree_more_${root.id}')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('tree_menu_delete')));
  }),
  // issues_1208b AS: 노드 타이머 창의 숫자 휠
  Scenario('영역 관리/타이머 창', (t, n) async {
    n.selectMainTab(.planner);
    n.setPlannerSubTab(.areas);
    await _settle(t);
    await t.tap(find.text('구조 편집').first);
    await _settle(t);
    await _tapVisible(t, find.textContaining(RegExp(r'^\d+/\d+분 · ')).first);
  }),
  Scenario('영역 관리/기간 카드 물려받음', (t, n) async {
    await _openMathDetail(t, n);
  }),
  Scenario('영역 관리/기간 카드 자기 기간', (t, n) async {
    n.setNodePeriod('math', (s: 701, e: 760));
    await _openMathDetail(t, n);
  }),
  Scenario(
    '기간 카드/하위 밖 경고',
    (t, n) async {
      // 하위(국어)를 학년도 안에 두고, 학년도 기간을 줄여 하위가 밖으로
      n.setNodePeriod('kor', (s: 1000, e: 1040));
      n.setNodePeriod('n28', (s: 690, e: 900));
    },
    standalone: () => ListView(
      padding: const EdgeInsets.all(16),
      children: const [NodePeriodCard(nodeId: 'n28')],
    ),
  ),
  Scenario(
    '기간 카드/무기한',
    _noop,
    standalone: () => ListView(
      padding: const EdgeInsets.all(16),
      children: const [NodePeriodCard(nodeId: 'gym')],
    ),
  ),
  Scenario(
    '기간 카드/상위 넘김 창',
    (t, n) async {
      showExceedsParentDialog(
        t.element(find.byType(NodePeriodCard)),
        parentName: '28학년도 수능',
        parent: (s: 690, e: 1053),
        wanted: (s: 600, e: 760),
      );
    },
    standalone: () => ListView(
      padding: const EdgeInsets.all(16),
      children: const [NodePeriodCard(nodeId: 'math')],
    ),
  ),
  Scenario('나에게 맞추기/설정에서 진입', (t, n) async {
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    appRouter.push(AppPage.onboarding.path);
  }),
  // issues_1208 S: 카탈로그 위젯 전부, 기간형은 지난 기간 비교까지
  Scenario('대시보드/모든 위젯', (t, n) async {
    n.setDashboardWidgets(dashboardWidgetCatalog.keys.toList());
    for (final item in dashboardWidgetCatalog.values) {
      if (item.hasPeriodOption) {
        n.setDashboardWidgetCompare(item.id, DashCompare.previous);
      }
    }
    n.selectMainTab(.dash);
  }),
  Scenario('대시보드/모든 위젯 월', (t, n) async {
    n.setDashboardWidgets(dashboardWidgetCatalog.keys.toList());
    for (final item in dashboardWidgetCatalog.values) {
      if (item.hasPeriodOption) {
        n.setDashboardWidgetPeriod(item.id, 'month');
        n.setDashboardWidgetCompare(item.id, DashCompare.previous);
      }
    }
    n.selectMainTab(.dash);
  }),
  // issues_1208b AN: 오늘 공부 시간 그래프 세 가지, 하위 계층으로 들어간 뒤
  Scenario('대시보드/오늘 그래프 하위', (t, n) async {
    n.setDashboardWidgets(const ['study_bar', 'study_donut', 'study_axis']);
    n.selectMainTab(.dash);
    await _settle(t);
    for (final k in ['bar', 'donut', 'axis']) {
      final open = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('g_${k}_open_'),
      );
      if (open.evaluate().isEmpty) continue;
      await t.ensureVisible(open.first);
      await _settle(t);
      await t.tap(open.first, warnIfMissed: false);
      await _settle(t);
    }
  }),
  Scenario('페이지/대시보드 설정 모든 위젯', (t, n) async {
    n.setDashboardWidgets(dashboardWidgetCatalog.keys.toList());
    appRouter.push(AppPage.dashboardSettings.path);
  }),
  Scenario('대시보드/긴 3줄 동기부여 문구', (t, n) async {
    n.updateMotivationBand(visible: true, quote: longQuote);
  }),
  // ── 감사 6단계: 테스트가 열지 않던 시트·창·탭 ──
  Scenario('분석/카드 상세 시트', (t, n) async {
    n.selectMainTab(.analysis);
    n.setAnalysisSubTab(.views);
    await _settle(t);
    await _tapVisible(t, find.text('공부 시간').first);
  }),
  Scenario('플래너/구조 편집', (t, n) async {
    n.selectMainTab(.planner);
    n.setPlannerSubTab(.areas);
    await _settle(t);
    await _tapVisible(t, find.text('구조 편집').first);
  }),
  Scenario('플래너/확인 처리 창', (t, n) async {
    appRouter.push(AppPage.specialList.path);
    await _settle(t);
    await _tapVisible(t, find.text('미적분 인강 31~33강').first);
  }),
  Scenario('시트/대상 고르기 계획 단계', (t, n) async {
    n.selectMainTab(.tracker);
    await t.pump();
    showNodePickerSheet(_homeContext(t), start: 'math');
    await _settle(t);
    await _tapVisible(t, find.text('이 노드로 재기'));
  }),
  Scenario(
    '트래커/측정 결과 대상 없음',
    _tab(.tracker, (n) {
      n.setTrackerSubTab(.stopwatch);
      n.setTrackerTarget(const TrackerTarget());
      n.startOrTogglePauseTimer();
      n.advance(5);
      n.stopActiveTimer();
    }),
  ),
  Scenario(
    '분석/회고 근거',
    _tab(.analysis, (n) {
      n.setAnalysisSubTab(.retro);
      n.startRetroDraft(
        const RetroDocument(
          id: 'retro_units',
          date: 701,
          title: '',
          units: [
            RetroUnit(
              kind: 'plan',
              conditionLabel: '이번 주 · 수능 › 28학년도 수능 › 수학 › 개념 학습',
              condition: RetroCondition(fromDay: 695, toDay: 701),
              plannedCount: 12,
              doneCount: 9,
              totalMinutes: 1234,
              recalculatedNow: true,
            ),
            RetroUnit(
              kind: 'time',
              conditionLabel: '이번 주 · 전체',
              condition: RetroCondition(fromDay: 695, toDay: 701),
              totalMinutes: 999,
              topLanes: [MapEntry('math', 300), MapEntry('kor', 120)],
            ),
          ],
        ),
      );
    }),
  ),
  Scenario('페이지/대시보드 설정', _route(.dashboardSettings)),
  Scenario('페이지/프로필', _route(.profile)),
  Scenario('페이지/동기화', _route(.syncPage)),
  Scenario('페이지/특이사항 목록', _route(.specialList)),
  Scenario('페이지/로그인', _route(.login)),
  Scenario('페이지/회원가입', _route(.signup)),
  Scenario('페이지/계정 찾기', _route(.findAccount)),
  Scenario('페이지/온보딩', _route(.onboarding)),
  for (var i = 1; i <= 10; i++)
    Scenario('온보딩/다음 $i', (t, n) async {
      appRouter.go(AppPage.onboarding.path);
      await _settle(t);
      for (var k = 0; k < i; k++) {
        await t.tap(find.byKey(const ValueKey('onb_next')));
        await _settle(t);
      }
    }),
  Scenario('온보딩/첫 영역 하위 노드', (t, n) async {
    appRouter.go(AppPage.onboarding.path);
    await _settle(t);
    for (var k = 0; k < 6; k++) {
      await t.tap(find.byKey(const ValueKey('onb_next')));
      await _settle(t);
    }
    final area = find.byKey(const ValueKey('onb_area_name'));
    await t.ensureVisible(area);
    await _settle(t);
    await t.enterText(area, '아주 긴 영역 이름이 들어가도 미리보기와 입력이 깨지지 않아야 한다');
    await _settle(t);
    final kid = find.byKey(const ValueKey('onb_kid_input'));
    for (final k in ['아주 긴 하위 노드 이름 하나', '식단', '수면', '스트레칭', '독서']) {
      await t.ensureVisible(kid);
      await _settle(t);
      await t.enterText(kid, k);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await _settle(t);
    }
  }),
  // issues_1208b AG: 하위 노드 색 점을 눌러 여는 색 고르기 창
  Scenario('온보딩/하위 노드 색 창', (t, n) async {
    appRouter.go(AppPage.onboarding.path);
    await _settle(t);
    for (var k = 0; k < 6; k++) {
      await t.tap(find.byKey(const ValueKey('onb_next')));
      await _settle(t);
    }
    final area = find.byKey(const ValueKey('onb_area_name'));
    await t.ensureVisible(area);
    await _settle(t);
    await t.enterText(area, '건강');
    await _settle(t);
    final kid = find.byKey(const ValueKey('onb_kid_input'));
    await t.ensureVisible(kid);
    await _settle(t);
    await t.enterText(kid, '아주 긴 하위 노드 이름이 들어가도 창 제목이 깨지지 않아야 한다');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
    await _tapVisible(t, find.byKey(const ValueKey('onb_kid_dot_0')));
  }),
  // issues_1208b BB: 측정 방식 단계의 시험 탭(트래커 시험 화면 축소 미리보기)
  Scenario('온보딩/측정 방식 시험', (t, n) async {
    appRouter.go(AppPage.onboarding.path);
    await _settle(t);
    for (var k = 0; k < 7; k++) {
      await t.tap(find.byKey(const ValueKey('onb_next')));
      await _settle(t);
    }
    await _tapVisible(t, find.text('시험').first);
  }),
];

Future<void> _loadFonts() async {
  final loader = FontLoader(AppTheme.fontFamily);
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('assets/fonts/NotoSansKR-$w.otf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// FlutterError 하나를 '종류 @ 위치' 한 줄로 줄인다.
String _summarize(FlutterErrorDetails d) {
  final head = d.exceptionAsString().split('\n').first;
  final text = d.toString();
  final where = RegExp(
    r'lib/[\w/]+\.dart:\d+',
  ).allMatches(text).map((m) => m.group(0)).toSet().join(', ');
  if (where.isNotEmpty) return '$head @ $where';
  // 위치가 없으면 creator 체인 앞부분으로 대신한다.
  final creator = RegExp(r'creator: (.+)').firstMatch(text)?.group(1) ?? '?';
  final chain = creator.split(' ← ').take(8).join(' ← ');
  return '$head @ [$chain]';
}

/// 허용 구역([AllowWrap]) 밖에서 두 줄 이상으로 그려진 글자를 찾는다.
List<String> _multiLineTexts() {
  final out = <String>[];
  for (final el in find.byType(RichText).evaluate()) {
    final ro = el.renderObject;
    if (ro is! RenderParagraph || !ro.hasSize || ro.size.isEmpty) continue;
    var allowed = false;
    el.visitAncestorElements((a) {
      if (a.widget is AllowWrap) allowed = true;
      return !allowed;
    });
    if (allowed) continue;
    final text = ro.text.toPlainText();
    if (text.isEmpty) continue;
    final boxes = ro.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    );
    // 줄 수: 세로 범위가 겹치는 글자 상자는 같은 줄(크기가 다른 글자가
    // 섞여도 한 줄로 센다). 말줄임으로 가려진 줄은 세지 않는다.
    final visible = boxes.where((b) => b.top < ro.size.height - 1).toList()
      ..sort((a, b) => a.top.compareTo(b.top));
    var lines = 0;
    var lineBottom = double.negativeInfinity;
    for (final b in visible) {
      if (b.top >= lineBottom - 0.5) {
        lines++;
        lineBottom = b.bottom;
      } else if (b.bottom > lineBottom) {
        lineBottom = b.bottom;
      }
    }
    if (lines < 2) continue;
    final at = ro.localToGlobal(Offset.zero);
    String? src;
    var depth = 0;
    el.visitAncestorElements((a) {
      final nodes = debugTransformDebugCreator([
        DiagnosticsDebugCreator(DebugCreator(a)),
      ]);
      final m = RegExp(
        r'lib/[\w/]+\.dart:\d+',
      ).firstMatch(nodes.map((n) => n.toStringDeep()).join(' '));
      if (m != null) src = m.group(0);
      return src == null && ++depth < 12;
    });
    final head = text.length > 24 ? '${text.substring(0, 24)}…' : text;
    out.add(
      '두 줄 글자($lines줄) "${head.replaceAll('\n', '⏎')}" '
      '@ (${at.dx.round()}, ${at.dy.round()}) w=${ro.size.width.round()} '
      '[$src]',
    );
  }
  return out;
}

/// 빈 상태로도 돌리는 시나리오: 데이터를 고르는 준비 없이 화면만 여는 것
const emptyScenarios = {
  '온보딩/다음 1',
  '온보딩/다음 2',
  '온보딩/다음 3',
  '온보딩/다음 4',
  '온보딩/다음 5',
  '온보딩/다음 6',
  '온보딩/다음 7',
  '온보딩/다음 8',
  '온보딩/다음 9',
  '온보딩/다음 10',
  '온보딩/첫 영역 하위 노드',
  '온보딩/하위 노드 색 창',
  '온보딩/측정 방식 시험',
  '대시보드',
  '대시보드/모든 위젯',
  '페이지/플래너 디자인 설정',
  '트래커/포모도로',
  '트래커/카운트다운',
  '트래커/스톱워치',
  '트래커/시험',
  '트래커/기록',
  '트래커/기록 노드별 합계',
  '플래너/∞',
  '플래너/연',
  '플래너/월',
  '플래너/주',
  '플래너/일',
  '플래너/간트',
  '플래너/영역 관리',
  '플래너/기간 템플릿',
  '리마인더/전체',
  '리마인더/루틴',
  '리마인더/복습',
  '리마인더/투두',
  '분석/기본 보기',
  '분석/그래프 뷰',
  '분석/회고',
  '입력/계획',
  '입력/기록',
  '입력/계획 일정식',
  '입력/사유',
  '입력/기간 템플릿',
  '입력/리마인더 routine',
  '입력/리마인더 review',
  '입력/리마인더 todo',
  '입력/시험 템플릿',
  '입력/회고',
};

Future<List<String>> _run(
  WidgetTester t,
  Scenario sc,
  double w,
  double s, {
  double h = viewHeight,
  bool empty = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  // 빈 상태: 예시 데이터를 넣지 않는다(출시 때와 같음)
  final overrides = [
    if (empty)
      appSeedLoaderProvider.overrideWithValue(() async => <String, dynamic>{}),
  ];
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = s;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);

  final errors = <String>{};
  final prev = FlutterError.onError;
  FlutterError.onError = (d) => errors.add(_summarize(d));
  try {
    appRouter.go(AppPage.home.path);
    final standalone = sc.standalone;
    if (standalone == null) {
      await t.pumpWidget(
        ProviderScope(overrides: overrides, child: const StudyTrackerApp()),
      );
    } else {
      await t.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MinWidthFrame(child: child!),
            home: Scaffold(body: standalone()),
          ),
        ),
      );
    }
    await t.pump(const Duration(milliseconds: 100));
    // 시작 화면(대시보드) 오류는 대시보드 시나리오에서만 센다.
    if (standalone == null && sc.name != '대시보드') errors.clear();

    final container = ProviderScope.containerOf(
      t.element(
        find.byType(standalone == null ? StudyTrackerApp : MaterialApp),
      ),
    );
    await sc.setup(t, container.read(appStateProvider.notifier));
    // 시트·전환 애니메이션이 끝날 때까지
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    if (empty) {
      final st = container.read(appStateProvider);
      if (st.nodes.isNotEmpty ||
          st.bars.isNotEmpty ||
          st.trackerLogs.isNotEmpty) {
        errors.add('빈 상태가 아님 (예시 데이터가 들어감)');
      }
    }

    final marker = screenMarkers[sc.name];
    if (marker != null && find.textContaining(marker).evaluate().isEmpty) {
      errors.add('화면 표식 "$marker"을 찾지 못함 (시나리오 준비 실패)');
    }

    errors.addAll(_multiLineTexts());

    // 정리: 앱을 내리고 남은 타이머를 흘려보낸다.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  } finally {
    FlutterError.onError = prev;
  }
  return errors.toList();
}

void main() {
  tearDown(() => resetTestClock());
  setUpAll(_loadFonts);

  test('Noto Sans KR이 실제로 불러와졌다 (테스트 글꼴 Ahem이 아님)', () {
    double widthOf(String text) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 20),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      return tp.width;
    }

    // Ahem은 모든 글자가 정사각형이라 폭이 같다. 실제 글꼴이면 i가 M보다 훨씬 좁다.
    expect(widthOf('iiii'), lessThan(widthOf('MMMM') * 0.6));
  });

  // 데이터가 하나도 없을 때(출시 첫 실행): 화면마다 깨지지 않는다.
  group('빈 상태', () {
    for (final sc in scenarios.where((x) => emptyScenarios.contains(x.name))) {
      for (final w in widths) {
        for (final s in textScales) {
          final key = '빈 상태 ${sc.name} w=${w.toInt()} s=$s';
          testWidgets('${sc.name} w=${w.toInt()} s=$s', (t) async {
            final errors = await _run(t, sc, w, s, empty: true);
            expect(errors, isEmpty, reason: '[$key]\n${errors.join('\n')}');
          });
        }
      }
    }
  });

  for (final sc in scenarios) {
    group(sc.name, () {
      for (final w in widths) {
        for (final s in textScales) {
          final key = '${sc.name} w=${w.toInt()} s=$s';
          final known = knownFailures[key];
          testWidgets('w=${w.toInt()} s=$s', (t) async {
            final errors = await _run(t, sc, w, s);
            expect(errors, isEmpty, reason: '[$key]\n${errors.join('\n')}');
          }, skip: known != null);
        }
      }
      for (final w in extraWidths[sc.name] ?? const <double>[]) {
        for (final s in textScales) {
          final key = '${sc.name} w=${w.toInt()} s=$s';
          testWidgets('w=${w.toInt()} s=$s', (t) async {
            final errors = await _run(t, sc, w, s);
            expect(errors, isEmpty, reason: '[$key]\n${errors.join('\n')}');
          });
        }
      }
      if (sheetScenarios.contains(sc.name)) {
        for (final size in sheetSizes) {
          for (final s in textScales) {
            final key =
                '${sc.name} 크기 ${size.width.toInt()}x${size.height.toInt()} s=$s';
            testWidgets(
              '크기 ${size.width.toInt()}x${size.height.toInt()} s=$s',
              (t) async {
                final errors = await _run(t, sc, size.width, s, h: size.height);
                expect(errors, isEmpty, reason: '[$key]\n${errors.join('\n')}');
              },
            );
          }
        }
      }
      if (landscapeScenarios.contains(sc.name)) {
        for (final size in landscapeSizes) {
          for (final s in textScales) {
            final key =
                '${sc.name} ${size.width.toInt()}x${size.height.toInt()} s=$s';
            testWidgets(
              '가로 ${size.width.toInt()}x${size.height.toInt()} s=$s',
              (t) async {
                final errors = await _run(t, sc, size.width, s, h: size.height);
                expect(errors, isEmpty, reason: '[$key]\n${errors.join('\n')}');
              },
            );
          }
        }
      }
    });
  }
}
