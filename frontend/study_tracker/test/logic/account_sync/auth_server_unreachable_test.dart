// 기능: 가입·로그인에서 서버에 닿지 못하면 실패(계정을 기기에서 지어내지 않음)
// 근거: spec/decisions.md 2026-12-16 [말씀](로그인) "A, B 둘 다 하지?"(타임아웃
//       늘리기 + 오프라인 계정 안 만들기), 실패 문구 "서버에 연결하지 못했어요.
//       잠시 후 다시 시도해 주세요.", "그럼 걍 게스트 계정 보여주는거지",
//       설계 근거 (최신):502(서버 없이 쓰는 길은 게스트)
// 승인: 2026-12-16 사용자 승인(위 말씀의 테스트 "그래")
//
// 위치: 로그인 화면·회원가입 화면 → AppStateNotifier.login·signup →
//       AuthApiService.login·signup
// 전제: 게스트 프로필이고, 게스트 데이터(예시 데이터)가 있고, 기기에 계정
//       DB(user_*.db)가 없다
// 동작: 서버가 답하지 않거나(시간 초과) 500으로 답하는 상태에서 아이디·
//       비밀번호를 적고 로그인 / 가입하고 시작하기를 누름
// 안쪽: 프로필이 게스트 그대로이고, 게스트 데이터가 그대로이고, 계정 DB가
//       생기지 않고, 다시 켰을 때 열릴 마지막 사용자도 게스트다
// 바깥쪽: 정한 문구의 스낵바가 뜨고, 그 화면(로그인·회원가입)에 그대로 있다
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/config/api_host_url.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/feature/remote/provider/auth_provider.dart';
import 'package:study_tracker/feature/remote/service/auth_api_service.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';

import '../../helpers/app_harness.dart';

const _failText = '서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.';

/// 서버가 어떻게 답하는가
enum _Server {
  timeout('답하지 않음(시간 초과)'),
  error500('500으로 답함');

  const _Server(this.label);
  final String label;
}

/// 어느 화면에서 들어가려 하는가
enum _Door {
  login('로그인'),
  signup('가입');

  const _Door(this.label);
  final String label;
}

/// 테스트 저장소(SharedPreferences)에 있는 계정 DB(user_*.db)의 칸들
Future<List<String>> _accountDbKeys() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getKeys().where((k) => k.startsWith('db:user_')).toList();
}

void main() {
  for (final server in _Server.values) {
    for (final door in _Door.values) {
      testWidgets(
        '${door.label}: 서버가 ${server.label} → 실패 스낵바, 게스트 그대로, 계정 DB 없음',
        (t) async {
          final asked = <Uri>[];
          final client = MockClient((req) {
            asked.add(req.url);
            return switch (server) {
              _Server.timeout => Completer<http.Response>().future,
              _Server.error500 => Future.value(http.Response('', 500)),
            };
          });
          final h = await AppHarness.launch(
            t,
            size: const Size(390, 900),
            overrides: [
              authApiServiceProvider.overrideWithValue(
                AuthApiService(client: client),
              ),
            ],
          );
          appRouter.go(AppPage.login.path);
          await AppHarness.settle(t);
          if (door == _Door.signup) {
            appRouter.push(AppPage.signup.path);
            await AppHarness.settle(t);
          }
          final page = switch (door) {
            _Door.login => find.byType(LoginPage),
            _Door.signup => find.byType(SignupPage),
          };

          // 전제
          final before = h.st.toPersistJson();
          expect(h.st.user.isGuest, isTrue);
          expect(h.st.trackerLogs, isNotEmpty, reason: '게스트 데이터가 있음');
          expect(await _accountDbKeys(), isEmpty);
          expect(page, findsOneWidget);
          expect(find.text(_failText), findsNothing);
          expect(asked, isEmpty);

          // 동작
          Finder field(String label) => find.descendant(
            of: page,
            matching: find.widgetWithText(TextField, label),
          );
          await t.enterText(field('아이디'), 'kim');
          await t.enterText(field('비밀번호'), 'pw');
          if (door == _Door.signup) {
            await t.enterText(field('비밀번호 확인'), 'pw');
          }
          final button = find.widgetWithText(FilledButton, switch (door) {
            _Door.login => '로그인',
            _Door.signup => '가입하고 시작하기',
          });
          await t.ensureVisible(button);
          await t.tap(button);
          // 시간 초과는 10초를 다 기다린 뒤에 실패로 돌아온다
          await t.pump(const Duration(seconds: 9));
          if (server == _Server.timeout) {
            expect(
              find.text(_failText),
              findsNothing,
              reason: '10초 전에는 기다리는 중',
            );
          }
          await t.pump(const Duration(seconds: 2));
          await AppHarness.settle(t);
          expect(asked, [
            Uri.parse(switch (door) {
              _Door.login => ApiHostUrl.loginUrl,
              _Door.signup => ApiHostUrl.signupUrl,
            }),
          ], reason: '서버에 한 번 물어봄');

          // 안쪽
          expect(h.st.user.isGuest, isTrue);
          expect(h.st.toPersistJson(), before, reason: '게스트 데이터·설정 그대로');
          expect(await _accountDbKeys(), isEmpty, reason: 'user_*.db가 생기지 않음');
          expect(
            (await h.container.read(sessionStoreProvider).lastUser()).isGuest,
            isTrue,
            reason: '다시 켜도 게스트',
          );

          // 바깥쪽
          expect(find.text(_failText), findsOneWidget);
          expect(page, findsOneWidget);
          await h.dispose();
        },
      );
    }
  }
}
