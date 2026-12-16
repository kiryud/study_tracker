// 기능: 로그인 화면의 소셜 아이콘(G·A·K)은 회색이고, 누르면 계정을 만들지 않고
//       스낵바 "지금은 지원하지 않아요."만 뜬다
// 근거: spec/decisions.md 2026-12-16 [말씀] 로그인 "걍 회색 처리하면서 지금은
//       지원하지 않아요가 낫지 않나....", 페이지와 연결 (최신) "소셜 로그인 아이콘"
//
// 그리기 테스트: 아이콘 G·A·K 3개 × 폭 320·600·840·1280 × 글자 배율 1.0·1.3 마다
// - 전제: 게스트이고 로그인 화면에 G·A·K가 하나씩 보이며 스낵바는 없다
// - 세 글자 모두 회색(mute)이고 본문 글자색(ink)이 아니다
// - 그 아이콘을 누르면 스낵바 "지금은 지원하지 않아요."가 보인다
// - 누른 뒤에도 게스트 그대로이고 로그인 화면에 머문다
// - 그리기 오류(overflow)가 없다
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

const _widths = [320.0, 600.0, 840.0, 1280.0];
const _scales = [1.0, 1.3];
const _icons = ['G', 'A', 'K'];
const _message = '지금은 지원하지 않아요.';

Finder _ink(String text) => find.widgetWithText(InkWell, text);

void main() {
  tearDown(resetTestClock);

  for (final icon in _icons) {
    for (final w in _widths) {
      for (final s in _scales) {
        testWidgets('로그인 화면 소셜 $icon: 회색, 누르면 스낵바만 w=${w.toInt()} s=$s', (
          t,
        ) async {
          t.platformDispatcher.textScaleFactorTestValue = s;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await AppHarness.launch(t, size: Size(w, 1100));
          appRouter.go(AppPage.login.path);
          await AppHarness.settle(t);

          // 전제
          expect(h.st.user.isGuest, isTrue);
          final userBefore = h.st.user;
          expect(find.byType(LoginPage), findsOneWidget);
          for (final i in _icons) {
            expect(_ink(i), findsOneWidget, reason: i);
          }
          expect(find.text(_message), findsNothing);

          // 세 글자 모두 회색
          final c = t.element(find.byType(LoginPage)).colors;
          expect(c.mute, isNot(c.ink));
          for (final i in _icons) {
            final text = t.widget<Text>(
              find.descendant(of: _ink(i), matching: find.text(i)),
            );
            expect(text.style?.color, c.mute, reason: i);
          }

          await t.ensureVisible(_ink(icon));
          await t.pump();
          await t.tap(_ink(icon));
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));

          // 스낵바만 뜨고 계정·화면은 그대로
          expect(find.text(_message), findsOneWidget);
          expect(h.st.user.isGuest, isTrue);
          expect(h.st.user, userBefore);
          expect(find.byType(LoginPage), findsOneWidget);
          expect(t.takeException(), isNull);

          await AppHarness.settle(t);
          expect(find.byType(LoginPage), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }
  }
}
