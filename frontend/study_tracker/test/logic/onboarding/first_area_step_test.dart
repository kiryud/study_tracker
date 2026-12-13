// 기능: 나에게 맞추기 4/8 첫 영역 만들기
// 근거: spec/decisions.md:58, spec/decisions.md:59, spec/decisions.md:60
// 옮기기 전: test/onboarding_area_ag_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AG: 나에게 맞추기 '첫 영역 만들기' — 미리보기 연동, 기존 영역
// 펼쳐 보기, x로 하위 빼기, 영역 색 자동 배정·고르기, 하위 색 따로/따라가기,
// 입력칸 자리 고정, 하위 칩 줄 없음.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/pages/planner/views/tree_row.dart';

import '../../helpers/app_harness.dart';

final _next = find.byKey(const ValueKey('onb_next'));
final _preview = find.byKey(const ValueKey('onb_preview'));

Future<AppHarness> _openArea(WidgetTester t, {bool seed = true}) async {
  final h = await AppHarness.launch(
    t,
    size: const Size(390, 844),
    overrides: [
      ...AppHarness.offlineServer,
      // 빈 상태: 예시 데이터를 넣지 않는다
      if (!seed)
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
    ],
  );
  if (!seed) expect(h.st.nodes, isEmpty);
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != '첫 영역 만들기'; i++) {
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  expect(now(), '첫 영역 만들기');
  return h;
}

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(EditableText),
  matchRoot: true,
);

Future<void> _type(WidgetTester t, String key, String text) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await AppHarness.settle(t);
  await t.enterText(_field(key), text);
  await AppHarness.settle(t);
}

Future<void> _addKid(WidgetTester t, String name) async {
  await _type(t, 'onb_kid_input', name);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await AppHarness.settle(t);
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
}

Color _rowColor(WidgetTester t, String key) =>
    t.widget<TreeRow>(find.byKey(ValueKey(key))).color;

Future<void> _finish(WidgetTester t) async {
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != '공부하는 이유'; i++) {
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  await t.tap(_next);
  await AppHarness.settle(t);
}

void main() {
  testWidgets('이름을 치는 즉시 미리보기에 영역 줄, 하위는 그 아래(칩 줄 없음)', (t) async {
    final h = await _openArea(t);
    await _type(t, 'onb_area_name', '건강');
    expect(
      find.descendant(of: _preview, matching: find.text('건강')),
      findsOneWidget,
    );
    await _addKid(t, '줄넘기');
    final area = t.getRect(find.byKey(const ValueKey('onb_new_area')));
    final kid = t.getRect(find.byKey(const ValueKey('onb_kid_row_0')));
    expect(kid.top, greaterThanOrEqualTo(area.bottom - 0.5));
    expect(find.byType(InputChip), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('기존 영역은 흐린 글자로 보이고 펼쳐 하위를 볼 수 있다(고치기 없음)', (t) async {
    final h = await _openArea(t);
    final root = h.st.tree.roots.firstWhere(
      (r) => !r.isExpired && h.st.tree.kidsOf(r.id).isNotEmpty,
    );
    final row = find.byKey(ValueKey('onb_exist_${root.id}'));
    expect(row, findsOneWidget);
    expect(t.widget<TreeRow>(row).dimmed, isTrue);
    expect(t.widget<TreeRow>(row).trailing, isEmpty);
    final kid = h.st.tree.kidsOf(root.id).firstWhere((k) => !k.isExpired);
    expect(find.byKey(ValueKey('onb_exist_${kid.id}')), findsNothing);
    t.widget<TreeRow>(row).onToggle!();
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('onb_exist_${kid.id}')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('하위 줄의 x로 그 하위만 빠진다', (t) async {
    final h = await _openArea(t);
    await _type(t, 'onb_area_name', '건강');
    for (final k in ['식단', '수면', '스트레칭']) {
      await _addKid(t, k);
    }
    await _tap(t, find.byKey(const ValueKey('onb_kid_del_1')));
    expect(
      find.descendant(of: _preview, matching: find.text('수면')),
      findsNothing,
    );
    for (final k in ['식단', '스트레칭']) {
      expect(
        find.descendant(of: _preview, matching: find.text(k)),
        findsOneWidget,
      );
    }
    // x는 누를 수 있는 크기 40 이상
    final x = t.getSize(find.byKey(const ValueKey('onb_kid_del_0')));
    expect(x.width >= 40 && x.height >= 40, isTrue);
    await h.dispose();
  });

  testWidgets('고르지 않으면 기존 영역과 겹치지 않는 팔레트 색, 저장된다', (t) async {
    final h = await _openArea(t);
    final used = {
      for (final r in h.st.tree.roots)
        if (r.colorHex != null) r.colorHex!.toUpperCase(),
    };
    await _type(t, 'onb_area_name', '건강');
    final c = _rowColor(t, 'onb_new_area');
    final hex = AppColors.areaPaletteHex.firstWhere(
      (p) => AppColors.parseHex(p) == c,
    );
    expect(used.contains(hex.toUpperCase()), isFalse);
    await _finish(t);
    expect(h.st.tree.rootNamed('건강')!.colorHex, hex);
    await h.dispose();
  });

  testWidgets('하위 색: 기본은 영역 색을 따르고, 따로 고른 하위는 그대로', (t) async {
    final h = await _openArea(t);
    await _type(t, 'onb_area_name', '건강');
    await _addKid(t, '식단');
    await _addKid(t, '수면');
    // 영역 색을 바꾸면 두 하위가 같이 바뀐다
    await _tap(t, find.byKey(const ValueKey('onb_area_color_0')));
    final p0 = AppColors.parseHex(AppColors.areaPaletteHex[0]);
    expect(_rowColor(t, 'onb_new_area'), p0);
    expect(_rowColor(t, 'onb_kid_row_0'), p0);
    expect(_rowColor(t, 'onb_kid_row_1'), p0);
    // 둘째 하위만 따로
    await _tap(t, find.byKey(const ValueKey('onb_kid_dot_1')));
    await _tap(t, find.byKey(const ValueKey('kid_color_3')));
    final p3 = AppColors.parseHex(AppColors.areaPaletteHex[3]);
    expect(_rowColor(t, 'onb_kid_row_1'), p3);
    // 영역 색을 다시 바꾸면 따로 정하지 않은 하위만 따라간다
    await _tap(t, find.byKey(const ValueKey('onb_area_color_5')));
    final p5 = AppColors.parseHex(AppColors.areaPaletteHex[5]);
    expect(_rowColor(t, 'onb_kid_row_0'), p5);
    expect(_rowColor(t, 'onb_kid_row_1'), p3);
    await _finish(t);
    final root = h.st.tree.rootNamed('건강')!;
    expect(root.colorHex, AppColors.areaPaletteHex[5]);
    final lanes = {
      for (final k in h.st.tree.kidsOf(root.id)) k.name: h.st.laneById(k.id)!,
    };
    expect(lanes['식단']!.colorHex, AppColors.areaPaletteHex[5]);
    expect(lanes['식단']!.ownColor, isFalse);
    expect(lanes['수면']!.colorHex, AppColors.areaPaletteHex[3]);
    expect(lanes['수면']!.ownColor, isTrue);
    await h.dispose();
  });

  testWidgets('자유 색: HEX로 고르면 그 색, 버튼이 골라진 모양', (t) async {
    final h = await _openArea(t);
    await _type(t, 'onb_area_name', '건강');
    await _tap(t, find.byKey(const ValueKey('onb_area_color_free')));
    await t.enterText(find.byKey(const ValueKey('color_free_hex')), '#123456');
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('color_free_ok')));
    await AppHarness.settle(t);
    expect(_rowColor(t, 'onb_new_area'), const Color(0xFF123456));
    await h.dispose();
  });

  for (final seed in [true, false]) {
    // 하위는 이 단계에서 3개까지(issues_1208b AY). 다 차서 안내가 떠도
    // 입력칸·버튼 자리는 그대로다.
    testWidgets('하위 0·3개에서 입력칸·버튼 자리 같음(${seed ? '예시' : '빈'} 데이터)', (t) async {
      final h = await _openArea(t, seed: seed);
      await _type(t, 'onb_area_name', '건강');
      final scroll = Scrollable.of(
        t.element(find.byKey(const ValueKey('onb_area_name'))),
      ).position;
      Offset at(String key) => t.getTopLeft(find.byKey(ValueKey(key)));
      Rect pos() => Rect.fromPoints(
        at('onb_kid_input') + Offset(0, scroll.pixels),
        at('onb_next'),
      );
      final p0 = pos();
      for (var i = 0; i < 3; i++) {
        await _addKid(t, '하위 $i');
      }
      expect(find.byKey(const ValueKey('onb_kid_limit')), findsOneWidget);
      expect(pos(), p0);
      // 마지막 줄은 미리보기 안에 보인다(넘치면 미리보기 안에서만 스크롤)
      final last = t.getRect(find.byKey(const ValueKey('onb_kid_row_2')));
      final box = t.getRect(_preview);
      expect(last.bottom, lessThanOrEqualTo(box.bottom + 0.5));
      expect(last.top, greaterThanOrEqualTo(box.top - 0.5));
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
