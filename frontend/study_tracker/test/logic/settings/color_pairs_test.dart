import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
}
