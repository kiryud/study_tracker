// 사용 흐름 테스트(spec/night_1210.md N4). '페이지와 연결 (최신)'의 주요 동작
// 흐름을 빈 데이터에서 시작해 사용자가 누르는 순서대로 따라간다.
//
// 막히는 단계에서 앱을 고치지 않는다: 그 단계에서 흐름을 멈추고 이유를
// 결과 파일(spec/flow_test_1210.jsonl)에 적은 뒤 다음 흐름으로 간다. 그래서
// 테스트 자체는 실패하지 않는다(결과는 파일을 본다).
//
// 실행: flutter test test/flows/flows_1210_test.dart
// (integration_test/flows_1210_test.dart는 기기에서 돌리는 입구다. 기기에서는
// 실제 프로필 DB를 쓰게 되므로 이번 조사에서는 돌리지 않았다.)
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';
import 'package:study_tracker/ui/pages/auth/onboarding_page.dart';
import 'package:study_tracker/ui/pages/dashboard/dashboard_page.dart';
import 'package:study_tracker/ui/widget/common/app_shell_scaffold.dart';

import '../test/helpers/app_harness.dart';

const _resultFile = '../../spec/flow_test_1210.jsonl';
const _dayMs = 24 * 3600 * 1000;

class _Blocked implements Exception {
  _Blocked(this.why);
  final String why;
  @override
  String toString() => why;
}

/// 한 흐름: 단계를 차례로 돌리고, 막히면 그 단계 번호와 이유를 남긴다.
class _Flow {
  _Flow(this.name, this.t);
  final String name;
  final WidgetTester t;
  final done = <String>[];
  int? blockedAt;
  String? why;

  Future<void> step(String what, Future<void> Function() run) async {
    if (blockedAt != null) return;
    try {
      await run();
      final e = t.takeException();
      if (e != null) throw _Blocked('화면 오류: ${e.toString().split('\n').first}');
      done.add(what);
    } catch (e) {
      blockedAt = done.length + 1;
      final snack = t
          .widgetList<Text>(
            find.descendant(
              of: find.byType(SnackBar),
              matching: find.byType(Text),
            ),
          )
          .map((x) => x.data ?? '')
          .where((x) => x.isNotEmpty)
          .join(' / ');
      why =
          '$what → ${e.toString().split('\n').first}'
          '${snack.isEmpty ? '' : ' (그때 스낵바: $snack)'}';
      t.takeException();
    }
  }

  void save() {
    File(_resultFile).writeAsStringSync(
      '${jsonEncode({'flow': name, 'done': done, 'blockedAt': blockedAt, 'why': why})}\n',
      mode: FileMode.append,
    );
  }
}

Future<void> _settle(WidgetTester t) => AppHarness.settle(t);

Future<void> _tap(WidgetTester t, Finder f, String what) async {
  if (f.evaluate().isEmpty) throw _Blocked('화면에 없음: $what');
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 100));
  await t.tap(f.first, warnIfMissed: false);
  await _settle(t);
}

Future<void> _key(WidgetTester t, String k) =>
    _tap(t, find.byKey(ValueKey(k)), '키 $k');
Future<void> _text(WidgetTester t, String s) =>
    _tap(t, find.text(s), '글자 "$s"');
Future<void> _tip(WidgetTester t, String s) =>
    _tap(t, find.byTooltip(s), '툴팁 "$s"');

/// 하단 내비(폰 세로)의 탭 이름 누르기
Future<void> _nav(WidgetTester t, String label) => _tap(
  t,
  find.descendant(
    of: find.byType(BottomAppBar).evaluate().isEmpty
        ? find.byType(Scaffold).first
        : find.byType(BottomAppBar),
    matching: find.text(label),
  ),
  '내비 "$label"',
);

Future<void> _type(WidgetTester t, Finder f, String text, String what) async {
  if (f.evaluate().isEmpty) throw _Blocked('입력칸이 화면에 없음: $what');
  await t.ensureVisible(f.first);
  await t.enterText(f.first, text);
  await _settle(t);
}

void _expect(bool ok, String what) {
  if (!ok) throw _Blocked('기대와 다름: $what');
}

Future<AppHarness> _launchEmpty(WidgetTester t) => AppHarness.launch(
  t,
  size: const Size(390, 844),
  overrides: [
    ...AppHarness.offlineServer,
    appSeedLoaderProvider.overrideWithValue(() async => <String, dynamic>{}),
  ],
);

/// 영역 하나와 그 아래 노드 하나를 화면으로 만든다(여러 흐름의 앞 단계)
Future<void> _makeAreaAndNode(_Flow f, AppHarness h) async {
  final t = f.t;
  await f.step('하단 내비 플래너', () => _nav(t, '플래너'));
  await f.step('미니 탭 영역 관리', () => _text(t, '영역 관리'));
  await f.step('구조 편집', () => _text(t, '구조 편집'));
  await f.step('영역 추가 누르기', () => _key(t, 'tree_add_area'));
  await f.step('영역 이름 입력 후 추가', () async {
    await _type(t, find.byKey(const ValueKey('tree_add_input')), '공부', '영역 이름');
    await _key(t, 'tree_add_ok');
    _expect(h.st.tree.roots.any((n) => n.name == '공부'), '영역 "공부"가 생김');
  });
  await f.step('영역 줄의 하위 추가', () => _tip(t, '하위 추가'));
  await f.step('하위 이름 입력 후 추가', () async {
    await _type(t, find.byKey(const ValueKey('tree_add_input')), '수학', '하위 이름');
    await _key(t, 'tree_add_ok');
    _expect(h.st.tree.nodes.any((n) => n.name == '수학'), '노드 "수학"이 생김');
  });
}

void flowsMain() {
  setUpAll(() {
    final f = File(_resultFile);
    if (f.existsSync()) f.deleteSync();
  });

  // 첫 실행은 로그인 화면 → 게스트로 시작하기 → 나에게 맞추기 → 대시보드
  // (연결:28~40, 결정 2026-12-13 "게스트로 로그인이 있으니까 그쪽으로").
  // 이 흐름은 expect로 확인하므로 어긋나면 테스트가 실패한다.
  testWidgets('F1 첫 실행 → 나에게 맞추기', (t) async {
    FirstRunGate.enabled = true;
    addTearDown(() => FirstRunGate.enabled = false);
    final h = await _launchEmpty(t);
    final f = _Flow('F1 첫 실행 → 나에게 맞추기', t);
    addTearDown(f.save);
    // 전제: 빈 데이터, 첫 화면은 로그인 화면
    expect(h.st.nodes, isEmpty);
    expect(h.st.bars, isEmpty);
    expect(h.st.hasCompletedOnboarding, isFalse);
    expect(find.byType(LoginPage), findsOneWidget);

    await f.step('게스트로 시작하기', () => _text(t, '게스트로 시작하기'));
    expect(f.blockedAt, isNull, reason: f.why);
    expect(find.byType(OnboardingFitPage), findsOneWidget);

    await f.step('다음을 눌러 첫 영역 만들기 단계까지', () async {
      for (
        var i = 0;
        i < 12 &&
            find.byKey(const ValueKey('onb_area_name')).evaluate().isEmpty;
        i++
      ) {
        await _key(t, 'onb_next');
      }
    });
    expect(f.blockedAt, isNull, reason: f.why);
    expect(find.byKey(const ValueKey('onb_area_name')), findsOneWidget);

    await f.step('첫 영역 이름 입력', () async {
      await _type(
        t,
        find.byKey(const ValueKey('onb_area_name')),
        '공부',
        '영역 이름',
      );
    });
    await f.step('다음을 눌러 끝까지', () async {
      for (
        var i = 0;
        i < 12 && find.byKey(const ValueKey('onb_next')).evaluate().isNotEmpty;
        i++
      ) {
        await _key(t, 'onb_next');
      }
    });
    expect(f.blockedAt, isNull, reason: f.why);

    // 안쪽: 맞추기 완료가 저장되고 영역 "공부" 하나만 생김
    expect(h.st.hasCompletedOnboarding, isTrue);
    expect([for (final n in h.st.tree.roots) n.name], ['공부']);
    // 바깥쪽: 나에게 맞추기가 닫히고 대시보드
    expect(find.byType(OnboardingFitPage), findsNothing);
    expect(find.byType(DashboardPage), findsOneWidget);
    await h.dispose();
  });

  testWidgets('F2 영역과 노드 만들기', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F2 영역과 노드 만들기', t);
    await _makeAreaAndNode(f, h);
    f.save();
    await h.dispose();
  });

  testWidgets('F3 계획 세우기', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F3 계획 세우기', t);
    await _makeAreaAndNode(f, h);
    await f.step('미니 탭 플래너', () => _text(t, '플래너'));
    await f.step('툴바 모드 버튼을 계획 편집으로', () async {
      for (var i = 0; i < 3 && h.st.plannerInputMode != .planEdit; i++) {
        await _key(t, 'planner_mode');
      }
      _expect(h.st.plannerInputMode == .planEdit, '모드가 계획 편집');
    });
    await f.step('달력 빈 칸을 눌러 계획 입력 화면 열기', () async {
      // ∞ 보기 본문의 "수학" 열 아래 빈 칸(머리 아래 150px 지점)
      final head = find.text('수학');
      if (head.evaluate().isEmpty) throw _Blocked('∞ 보기 머리에 "수학" 열이 없음');
      final at = t.getCenter(head.first) + const Offset(0, 150);
      await t.tapAt(at);
      await _settle(t);
      _expect(
        find.byKey(const ValueKey('input_save')).evaluate().isNotEmpty,
        '계획 입력 화면(저장 버튼)이 열림',
      );
    });
    await f.step('제목 입력', () async {
      await _type(t, find.byType(TextField), '수학 1단원', '계획 제목(첫 입력칸)');
    });
    await f.step('저장', () => _key(t, 'input_save'));
    await f.step('계획이 생기고 ∞ 보기에 보임', () async {
      _expect(h.st.bars.isNotEmpty, '계획(bars)이 1개 이상');
      _expect(
        find.textContaining('수학 1단원').evaluate().isNotEmpty,
        '화면에 계획 제목이 보임',
      );
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F4 측정해서 기록 남기기', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F4 측정해서 기록 남기기', t);
    await _makeAreaAndNode(f, h);
    await f.step('하단 내비 트래커', () => _nav(t, '트래커'));
    await f.step('대상 칸 누르기(노드 고르기 시트)', () => _key(t, 'tracker_target_slot'));
    await f.step('영역 "공부" 고르기', () => _text(t, '공부'));
    await f.step('노드 "수학" 고르기', () => _text(t, '수학'));
    await f.step('고르기 확정(시트가 닫히고 대상이 정해짐)', () async {
      // 확정 버튼이 따로 있으면 누른다
      await _tap(
        t,
        find.byKey(const ValueKey('picker_confirm_probe')).evaluate().isEmpty
            ? find.descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(FilledButton),
              )
            : find.byKey(const ValueKey('picker_confirm_probe')),
        '고르기 시트의 채운 버튼',
      );
      _expect(h.st.trackerTarget?.nodeId != null, '트래커 대상에 노드가 들어감');
    });
    await f.step('시작', () => _tip(t, '시작'));
    await f.step('10분 흐름', () async {
      await h.advance(10 * 60 * 1000, stepMs: 30000);
      _expect(h.st.activeRun != null, '측정 중');
    });
    await f.step('정지 → 결과 창', () async {
      await _tip(t, '정지');
      _expect(
        find.byKey(const ValueKey('stop_result_dialog')).evaluate().isNotEmpty,
        '결과 창이 뜸',
      );
    });
    await f.step('결과 창에서 저장(주 버튼)', () async {
      final b = find.descendant(
        of: find.byKey(const ValueKey('stop_result_buttons')),
        matching: find.byType(FilledButton),
      );
      await _tap(t, b, '결과 창의 채운 버튼');
    });
    await f.step('기록이 남음(트래커 기록 1건, 노드 연결)', () async {
      _expect(h.st.pendingStopResult == null, '결과 창 처리 끝');
      _expect(h.st.trackerLogs.isNotEmpty, '트래커 기록이 1건 이상');
      _expect(h.st.trackerLogs.first.nodeId != null, '기록에 노드가 붙음');
    });
    await f.step('트래커 기록 칸에서 보임', () async {
      await _text(t, '기록');
      _expect(find.textContaining('수학').evaluate().isNotEmpty, '기록 줄에 "수학"');
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F5 확인 필요 처리와 사유', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F5 확인 필요 처리와 사유', t);
    await _makeAreaAndNode(f, h);
    await f.step('(준비) 오늘 하루짜리 계획을 화면 없이 넣음', () async {
      final lane = h.st.lanes.firstOrNull;
      if (lane == null) throw _Blocked('계획을 둘 줄(lane)이 없음');
      final before = h.st.bars.length;
      h.n.addPlanFromInput(
        laneId: lane.id,
        kind: '해야 하는 것',
        title: '지난 계획',
        startDay: h.st.todayIndex,
        endDay: h.st.todayIndex,
      );
      _expect(h.st.bars.length == before + 1, '계획이 들어감');
    });
    await f.step('이틀 지남 → 확인 필요가 생김', () async {
      h.jumpWallClock(2 * _dayMs);
      h.n.refreshClock();
      await _settle(t);
      _expect(h.st.checks.isNotEmpty, '확인 필요(checks)가 1건 이상');
    });
    await f.step('특이사항 목록 열기', () async {
      appRouter.go(AppPage.specialList.path);
      await _settle(t);
      _expect(find.textContaining('지난 계획').evaluate().isNotEmpty, '목록에 항목');
    });
    await f.step(
      '항목 누르기 → 처리 창',
      () => _tap(t, find.textContaining('지난 계획'), '항목'),
    );
    await f.step('못 했음', () => _text(t, '못 했음'));
    await f.step('사유 입력 후 저장', () async {
      await _type(t, find.byType(TextField), '아파서 못 함', '사유');
      final save = find.widgetWithText(FilledButton, '저장');
      await _tap(t, save, '버튼 "저장"');
    });
    await f.step('못 했음으로 확정되고 사유가 남음', () async {
      _expect(h.st.reasons.isNotEmpty, '사유(reasons)가 1건 이상');
      _expect(
        h.st.checks.any((c) => c.status == PlanCheckStatus.notDone),
        '확인 필요 상태가 못 했음',
      );
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F6 분석과 회고', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F6 분석과 회고', t);
    await f.step('하단 내비 분석', () => _nav(t, '분석'));
    await f.step('미니 탭 회고', () => _text(t, '회고'));
    await f.step('회고 쓰기 시작 버튼', () async {
      for (final label in const ['회고하기', '회고 쓰기', '새 회고', '회고 추가']) {
        if (find.text(label).evaluate().isNotEmpty) {
          await _text(t, label);
          return;
        }
      }
      throw _Blocked('회고를 시작하는 버튼을 찾지 못함(회고하기/회고 쓰기/새 회고/회고 추가)');
    });
    await f.step('생각 입력', () async {
      await _type(t, find.byType(TextField), '이번 주는 수학만 했다', '생각');
    });
    await f.step('저장', () async {
      await _tap(t, find.widgetWithText(FilledButton, '저장'), '버튼 "저장"');
      _expect(h.st.retros.isNotEmpty, '회고(retros)가 1건 이상');
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F7 루틴 만들고 체크', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F7 루틴 만들고 체크', t);
    await f.step('하단 내비 리마인더', () => _nav(t, '리마인더'));
    await f.step(
      '+ 루틴',
      () => _tap(t, find.widgetWithText(TextButton, '루틴'), '+ 루틴'),
    );
    await f.step(
      '제목 입력',
      () => _type(t, find.byType(TextField), '물 2L', '루틴 제목'),
    );
    await f.step('저장', () => _key(t, 'input_save'));
    await f.step('루틴이 생기고 목록에 보임', () async {
      _expect(h.st.routines.any((r) => r.title == '물 2L'), '루틴이 생김');
      _expect(find.text('물 2L').evaluate().isNotEmpty, '목록에 보임');
    });
    await f.step('체크', () async {
      await _tap(t, find.byType(Checkbox), '체크 상자');
      _expect(h.st.routines.first.doneOn(h.st.todayIndex), '오늘 한 것으로 표시');
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F8 복습 등록하고 미루기·완료', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F8 복습 등록하고 미루기·완료', t);
    await f.step('하단 내비 리마인더', () => _nav(t, '리마인더'));
    await f.step(
      '+ 복습',
      () => _tap(t, find.widgetWithText(TextButton, '복습'), '+ 복습'),
    );
    await f.step(
      '제목 입력',
      () => _type(t, find.byType(TextField), '미적분 1강', '복습 제목'),
    );
    await f.step('저장', () => _key(t, 'input_save'));
    await f.step('복습이 생김', () async {
      _expect(h.st.reviews.any((r) => r.title == '미적분 1강'), '복습이 생김');
    });
    await f.step('첫 간격이 지난 날로', () async {
      final due = h.st.reviews.first.dueDay;
      if (due == null) throw _Blocked('복습에 예정일이 없음');
      h.jumpWallClock((due - h.st.todayIndex) * _dayMs);
      h.n.refreshClock();
      await _settle(t);
      _expect(find.text('미루기').evaluate().isNotEmpty, '오늘 할 복습에 미루기 버튼');
    });
    await f.step('미루기', () async {
      await _text(t, '미루기');
      _expect(h.st.reviews.first.postponements == 1, '미룬 횟수 1');
    });
    await f.step('미룬 날로 가서 완료', () async {
      final due = h.st.reviews.first.dueDay!;
      h.jumpWallClock((due - h.st.todayIndex) * _dayMs);
      h.n.refreshClock();
      await _settle(t);
      await _text(t, '완료');
      _expect(h.st.reviews.first.stage == 1, '다음 회차로 넘어감');
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F9 투두 만들고 기한 정하기', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F9 투두 만들고 기한 정하기', t);
    await _makeAreaAndNode(f, h);
    await f.step('하단 내비 리마인더', () => _nav(t, '리마인더'));
    await f.step(
      '+ 투두',
      () => _tap(t, find.widgetWithText(TextButton, '투두'), '+ 투두'),
    );
    await f.step(
      '제목 입력',
      () => _type(t, find.byType(TextField), '원서 사진 찍기', '투두 제목'),
    );
    await f.step('저장', () => _key(t, 'input_save'));
    await f.step('투두가 생김', () async {
      _expect(h.st.todos.any((x) => x.title == '원서 사진 찍기'), '투두가 생김');
    });
    await f.step('기한 정하기', () => _text(t, '기한 정하기'));
    await f.step('기한 창에서 노드 고르기', () async {
      await _key(t, 'todo_plan_node');
      await _text(t, '공부');
      await _text(t, '수학');
      await _tap(
        t,
        find.byKey(const ValueKey('picker_confirm_probe')).evaluate().isEmpty
            ? find.descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(FilledButton),
              )
            : find.byKey(const ValueKey('picker_confirm_probe')),
        '고르기 시트의 채운 버튼',
      );
    });
    await f.step('기한 저장', () => _key(t, 'todo_plan_save'));
    await f.step('플래너 계획(투두)이 생김', () async {
      _expect(h.st.bars.any((b) => b.todoId != null), '투두와 이어진 계획이 생김');
    });
    await f.step('체크하면 계획도 완료', () async {
      await _tap(t, find.byType(Checkbox), '체크 상자');
      _expect(h.st.todos.first.done, '투두 완료');
    });
    f.save();
    await h.dispose();
  });

  testWidgets('F10 실시간이 아닌 기록 추가', (t) async {
    final h = await _launchEmpty(t);
    final f = _Flow('F10 실시간이 아닌 기록 추가', t);
    await _makeAreaAndNode(f, h);
    await f.step('미니 탭 플래너', () => _text(t, '플래너'));
    await f.step('툴바 모드 버튼을 기록 추가로', () async {
      for (var i = 0; i < 3 && h.st.plannerInputMode != .recordAdd; i++) {
        await _key(t, 'planner_mode');
      }
      _expect(h.st.plannerInputMode == .recordAdd, '모드가 기록 추가');
    });
    await f.step('달력 빈 칸을 눌러 기록 입력 화면 열기', () async {
      final head = find.text('수학');
      if (head.evaluate().isEmpty) throw _Blocked('∞ 보기 머리에 "수학" 열이 없음');
      await t.tapAt(t.getCenter(head.first) + const Offset(0, 150));
      await _settle(t);
      _expect(
        find.byKey(const ValueKey('input_save')).evaluate().isNotEmpty,
        '기록 입력 화면(저장 버튼)이 열림',
      );
    });
    await f.step('제목 입력', () async {
      await _type(t, find.byType(TextField), '문제집 10쪽', '기록 제목(첫 입력칸)');
    });
    // 누른 칸의 기본 일시가 지금보다 뒤면 화면이 저장을 막는다. 그때 보이는
    // 문구를 그대로 적고, 시간 없는 "한 일"로 바꿔 이어 간다.
    const rangeErrors = [
      '기록은 지금보다 뒤일 수 없어요.',
      '끝이 시작보다 뒤여야 해요.',
      '끝 시각을 넣어 주세요.',
      '시각은 HH:MM으로 적어 주세요.',
    ];
    final shown = [
      for (final e in rangeErrors)
        if (find.text(e).evaluate().isNotEmpty) e,
    ];
    if (shown.isNotEmpty) {
      f.done.add('※ 일시 칸 아래 문구: ${shown.join(' / ')} (저장 버튼이 꺼져 있음)');
      await f.step('시간 없이 "한 일"로만 남기기 켜기', () async {
        await _tap(t, find.byType(SwitchListTile), '시간 없이 스위치');
      });
    }
    await f.step('저장', () async {
      await _key(t, 'input_save');
      _expect(h.st.plannerRecords.isNotEmpty, '한 일(plannerRecords)이 1건 이상');
    });
    f.save();
    await h.dispose();
  });
}
