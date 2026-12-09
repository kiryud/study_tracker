// 설정·나에게 맞추기 동작 검사 (2026-12-06 사용자 지시 반영분)
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/ui/widget/common/app_number_field.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/pomodoro_color_pair.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 앱을 띄우고 [path]로 이동한 뒤 상태를 읽을 수 있는 함수를 돌려준다.
Future<AppState Function()> _launch(WidgetTester t, AppPage page) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  if (page != AppPage.home) {
    appRouter.go(page.path);
    await _settle(t);
  }
  final container = ProviderScope.containerOf(
    t.element(find.byType(StudyTrackerApp)),
  );
  return () => container.read(appStateProvider);
}

/// 앱을 내리고 남은 타이머를 흘려보낸다.
Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

Finder _rowOf(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(Row)).first;

/// 칩의 × (M3 기본 Icons.clear, M2 Icons.cancel)
final _chipDeleteIcon = find.byWidgetPredicate(
  (w) => w is Icon && (w.icon == Icons.clear || w.icon == Icons.cancel),
);

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
}

void main() {
  testWidgets('동기부여 문구는 저장을 눌러야 반영되고 4번째 줄은 들어가지 않는다', (t) async {
    final st = await _launch(t, AppPage.settings);
    final before = st().motivationQuote;
    final field = find.widgetWithText(TextField, '동기부여 문구');
    await t.ensureVisible(field);
    await t.enterText(field, '하나\n둘\n셋\n넷');
    await _settle(t);

    final ctrl = t.widget<TextField>(field).controller!;
    expect(ctrl.text, '하나\n둘\n셋');
    expect(st().motivationQuote, before, reason: '저장 전에는 그대로');

    final save = find.descendant(
      of: find.ancestor(of: field, matching: find.byType(Column)).first,
      matching: find.widgetWithText(FilledButton, '저장'),
    );
    await _tapVisible(t, save);
    expect(st().motivationQuote, '하나\n둘\n셋');
    await _teardown(t);
  });

  // issues_1208b BE: 숫자 휠 대신 숫자 입력칸. 평소에는 값만, 누르면 지금
  // 값이 든 숫자 키보드 입력, 범위 밖 값은 저장할 때 최소·최대로 되돌린다.
  Finder fieldOf(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  Future<void> fieldType(WidgetTester t, String key, String text) async {
    final f = fieldOf(key);
    await t.ensureVisible(f);
    await _settle(t);
    await t.tap(f);
    await _settle(t);
    await t.enterText(f, text);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
  }

  testWidgets('타이머 기본값: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 최소·최대로', (t) async {
    final st = await _launch(t, AppPage.settings);
    final focus0 = st().defaultFocusMin;
    final row = _rowOf('집중 시간');
    expect(
      find.descendant(of: row, matching: find.byType(IconButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: row, matching: find.byType(ListWheelScrollView)),
      findsNothing,
    );
    final field = fieldOf('settings_focus_min');
    // 평소: 값만(테두리 없음), 위아래 숫자 없음
    expect(t.widget<TextField>(field).controller!.text, '$focus0');
    expect(
      t.widget<TextField>(field).decoration!.enabledBorder!.borderSide,
      BorderSide.none,
    );
    expect(
      find.descendant(of: row, matching: find.text('${focus0 + 1}')),
      findsNothing,
    );
    await t.ensureVisible(field);
    await _settle(t);
    await t.tap(field);
    await _settle(t);
    expect(t.widget<TextField>(field).keyboardType, TextInputType.number);
    await t.enterText(field, '40');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
    expect(st().defaultFocusMin, 40);
    await fieldType(t, 'settings_focus_min', '999');
    expect(st().defaultFocusMin, AppState.focusMinRange.max);
    await fieldType(t, 'settings_focus_min', '1');
    expect(st().defaultFocusMin, AppState.focusMinRange.min);
    // 되돌린 값이 칸에도 보인다
    expect(
      t.widget<TextField>(field).controller!.text,
      '${AppState.focusMinRange.min}',
    );
    // 비우고 마치면 원래 값
    await fieldType(t, 'settings_focus_min', '');
    expect(st().defaultFocusMin, AppState.focusMinRange.min);
    expect(
      t.widget<TextField>(field).controller!.text,
      '${AppState.focusMinRange.min}',
    );
    // 완료를 누르지 않아도 적는 대로 들어간다
    await t.tap(field);
    await _settle(t);
    await t.enterText(field, '33');
    await _settle(t);
    expect(st().defaultFocusMin, 33);
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(t);
    await fieldType(t, 'settings_break_min', '0');
    expect(st().defaultBreakMin, AppState.breakMinRange.min);
    expect(AppNumberField.maxValue, 999);
    await _teardown(t);
  });

  testWidgets('복습 간격: 숫자 입력 + 추가, 다 지우면 안내 문구, 간격 없이 복습 등록', (t) async {
    final st = await _launch(t, AppPage.settings);
    final notifier = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider.notifier);
    expect(find.textContaining('+ 2일'), findsNothing);

    final add = find.widgetWithText(TextField, '간격 추가 (일)');
    await t.ensureVisible(add);
    await t.enterText(add, '${st().reviewIntervals.first}');
    await _tapVisible(t, find.widgetWithText(FilledButton, '추가'));
    expect(find.text('이미 있는 간격이에요.'), findsOneWidget);

    await t.enterText(add, '45');
    await _tapVisible(t, find.widgetWithText(FilledButton, '추가'));
    expect(st().reviewIntervals, contains(45));

    // 칩 ×로 전부 지울 수 있다.
    while (st().reviewIntervals.isNotEmpty) {
      final d = st().reviewIntervals.first;
      final chip = find.widgetWithText(InputChip, '$d일');
      await _tapVisible(
        t,
        find.descendant(of: chip, matching: _chipDeleteIcon),
      );
    }
    expect(find.text('복습 알림이 작동하지 않아요'), findsOneWidget);

    // 간격 없이 등록해도 죽지 않고 다음 날짜가 비어 있다.
    notifier.addReviewEntry(title: '간격 없는 복습');
    expect(
      st().reviews.firstWhere((r) => r.title == '간격 없는 복습').dueDay,
      isNull,
    );
    await _teardown(t);
  });

  testWidgets('미루기 제한 횟수·미루는 간격: 숫자 입력칸, 범위 밖은 최대로', (t) async {
    final st = await _launch(t, AppPage.settings);
    for (final (key, label, read, range) in [
      (
        'settings_max_postpone',
        '연속 미루기 제한 횟수',
        () => st().maxPostponements,
        AppState.maxPostponementsRange,
      ),
      (
        'settings_miss_delay',
        '미루거나 놓친 복습을 미루는 간격',
        () => st().missDelayDays,
        AppState.missDelayDaysRange,
      ),
    ]) {
      expect(
        find.descendant(of: _rowOf(label), matching: find.byType(IconButton)),
        findsNothing,
      );
      final next = read() == 2 ? 3 : 2;
      await fieldType(t, key, '$next');
      expect(read(), next);
      await fieldType(t, key, '${range.max + 1}');
      expect(read(), range.max);
    }
    await _teardown(t);
  });

  testWidgets('색 쌍: + 로 추가하면 선택, 기본 쌍은 × 없음, 직접 만든 쌍은 눌러 고치고 ×로 삭제', (t) async {
    final st = await _launch(t, AppPage.settings);
    expect(find.text('포모도로 색 쌍'), findsOneWidget);
    expect(find.textContaining('1바퀴 / 2바퀴'), findsNothing);
    // 기본 4개는 ChoiceChip(삭제 없음)
    expect(find.widgetWithText(ChoiceChip, '토마토'), findsOneWidget);
    expect(
      find.byType(InputChip).evaluate().length,
      st().reviewIntervals.length,
    );

    final dialogSave = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, '저장'),
    );
    await _tapVisible(t, find.byTooltip('새 색 쌍'));
    expect(find.text('새 색 쌍'), findsWidgets);
    await t.enterText(find.widgetWithText(TextField, '이름'), '내 색');
    await t.enterText(find.widgetWithText(TextField, '메인 (집중) HEX'), '#123456');
    await t.enterText(find.widgetWithText(TextField, '서브 (휴식) HEX'), 'zz');
    await _settle(t);
    expect(find.text('#RRGGBB 형식으로 적어 주세요.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '서브 (휴식) HEX'), '#ABCDEF');
    await _settle(t);
    await t.tap(dialogSave);
    await _settle(t);

    final mine = st().customPomoPairs.single;
    expect(mine.name, '내 색');
    expect(st().pomoColorId, mine.id);
    expect(st().pomoPair.main, const Color(0xFF123456));
    expect(st().pomoPair.sub, const Color(0xFFABCDEF));

    // 직접 만든 칩을 누르면 고치기 창
    await t.tap(find.text('토마토'));
    await _settle(t);
    expect(st().pomoColorId, 'tomato');
    final chip = find.widgetWithText(InputChip, '내 색');
    await _tapVisible(t, find.descendant(of: chip, matching: find.text('내 색')));
    expect(st().pomoColorId, mine.id);
    expect(find.text('색 쌍 고치기'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '이름'), '고친 색');
    await _settle(t);
    await t.tap(dialogSave);
    await _settle(t);
    expect(st().customPomoPairs.single.name, '고친 색');

    // ×로 삭제 → 확인 → 토마토로
    await _tapVisible(
      t,
      find.descendant(
        of: find.widgetWithText(InputChip, '고친 색'),
        matching: _chipDeleteIcon,
      ),
    );
    await t.tap(find.widgetWithText(FilledButton, '지우기'));
    await _settle(t);
    expect(st().customPomoPairs, isEmpty);
    expect(st().pomoColorId, 'tomato');
    await _teardown(t);
  });

  test('색 계산: 휴식=서브, 2바퀴째·아우라는 흰색을 섞은 값, 기본 휴식 색', () {
    const p = PomodoroColorPair(
      id: 'x',
      name: 'x',
      main: Color(0xFF000000),
      sub: Color(0xFF00FF00),
    );
    expect(p.activeColor(isBreak: true, lap: 1), p.sub);
    expect(p.activeColor(isBreak: false, lap: 1), p.main);
    expect(
      p.activeColor(isBreak: false, lap: 2),
      Color.lerp(p.main, const Color(0xFFFFFFFF), 0.45),
    );
    expect(
      PomodoroColorPair.auraOf(p.sub),
      Color.lerp(p.sub, const Color(0xFFFFFFFF), 0.35),
    );
    final subs = {
      for (final b in PomodoroColorPair.builtIns) b.id: colorToHex(b.sub),
    };
    expect(subs, {
      'tomato': '#43A047',
      'ocean': '#F6BF26',
      'forest': '#4FC3F7',
      'grape': '#7CB342',
    });
  });

  testWidgets('설정 상단 칩: 들어가면 폭 전체에 펼치고, 모자라면 한 줄 가로 스크롤', (t) async {
    for (final w in [600.0, 395.0, 320.0]) {
      await _launch(t, AppPage.settings);
      t.platformDispatcher.textScaleFactorTestValue = w == 395 ? 1.3 : 1.0;
      t.view.physicalSize = Size(w, 800);
      await _settle(t);
      final first = find.widgetWithText(ActionChip, '앱 전체');
      final last = find.widgetWithText(ActionChip, '리마인더');
      final scroll = find.ancestor(
        of: first,
        matching: find.byWidgetPredicate(
          (wd) => wd is Scrollable && wd.axisDirection == AxisDirection.right,
        ),
      );
      final extent = t.state<ScrollableState>(scroll).position.maxScrollExtent;
      expect(t.getTopLeft(first).dy, t.getTopLeft(last).dy, reason: '한 줄');
      if (extent == 0) {
        final bodyW = math.min(w, 640.0);
        final left = (w - bodyW) / 2;
        expect(t.getTopLeft(first).dx, closeTo(left + 12, 0.5), reason: 'w=$w');
        expect(
          t.getTopRight(last).dx,
          closeTo(left + bodyW - 12, 0.5),
          reason: 'w=$w',
        );
      }
      if (w == 600) expect(extent, 0, reason: '넓으면 펼침');
      if (w == 320) expect(extent, greaterThan(0), reason: '좁으면 스크롤');
      t.platformDispatcher.clearAllTestValues();
      await _teardown(t);
    }
  });

  testWidgets('트래커: 포모도로에서 팔레트로 색 시트, 누르면 적용·닫힘(측정 중 포함)', (t) async {
    final st = await _launch(t, AppPage.home);
    final n = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider.notifier);
    n.selectMainTab(.tracker);
    n.setTrackerSubTab(.pomo);
    n.setPomoView(.dial);
    n.startOrTogglePauseTimer();
    await _settle(t);
    expect(st().activeRun, isNotNull);

    await t.tap(find.byTooltip('포모도로 색 바꾸기'));
    await _settle(t);
    expect(find.text('포모도로 색'), findsOneWidget);
    await t.tap(find.text('바다'));
    await _settle(t);
    expect(st().pomoColorId, 'ocean');
    expect(find.text('포모도로 색'), findsNothing);
    expect(st().activeRun, isNotNull, reason: '측정은 그대로');

    // 보기 캡슐(시계 | LED 숫자 아이콘)은 같은 측정의 보기라 측정 중에도 바뀐다.
    expect(find.byIcon(LucideIcons.clock), findsWidgets);
    await t.ensureVisible(find.byTooltip('카운트다운'));
    await t.tap(find.byTooltip('카운트다운'));
    await _settle(t);
    expect(st().pomoView, PomoView.countdown);
    expect(st().activeRun, isNotNull, reason: '측정은 그대로');
    expect(find.byTooltip('숫자 표시 바꾸기'), findsOneWidget);
    await _teardown(t);
  });

  testWidgets('타이머 배속 전환 칩과 튜토리얼 다시 보기 항목이 없다', (t) async {
    await _launch(t, AppPage.home);
    expect(find.text('1×'), findsNothing);
    expect(find.text('60×'), findsNothing);
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    expect(find.text('튜토리얼 다시 보기'), findsNothing);
    appRouter.go(AppPage.profile.path);
    await _settle(t);
    expect(find.text('튜토리얼 다시 보기'), findsNothing);
    expect(find.text('나에게 맞추기'), findsOneWidget);
    await _teardown(t);
  });

  testWidgets('나에게 맞추기: 첫 실행이면 첫 단계에 이전이 없고 설명 건너뛰기도 없다', (t) async {
    await _launch(t, AppPage.onboarding);
    expect(find.text('이전'), findsNothing);
    expect(find.text('설명 건너뛰기'), findsNothing);
    await t.tap(find.text('다음'));
    await _settle(t);
    expect(find.text('설명 건너뛰기'), findsNothing);
    expect(find.textContaining('비워 두고 넘어가면'), findsNothing);
    await _teardown(t);
  });

  testWidgets('나에게 맞추기: 설정에서 들어오면 첫 단계 이전으로 설정에 돌아간다', (t) async {
    await _launch(t, AppPage.settings);
    appRouter.push(AppPage.onboarding.path);
    await _settle(t);
    expect(find.text('이전'), findsOneWidget);
    await t.tap(find.text('이전'));
    await _settle(t);
    expect(find.text('∞ 보기 반 칸 모양'), findsOneWidget);
    await _teardown(t);
  });
}
