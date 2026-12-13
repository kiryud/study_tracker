// 기능: 설정: 반 칸 모양 이름, 타이머 기본 모드
// 근거: 근거 못 찾음
// 옮기기 전: test/az_decisions_test.dart
//
// 옮기기 전 머리말:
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

import '../../helpers/app_harness.dart';

void main() {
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
}
