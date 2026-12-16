// 기능: I/O를 기다리는 동안 그 화면의 실행 버튼이 모두 잠긴다
// 근거: spec/decisions.md 2026-12-16 [말씀] 버튼 "모든 버튼은 아이오주엥
//       잠겨야징"(I/O 중에는 모든 버튼이 잠겨야 한다), CLAUDE.md "I/O…를
//       기다리는 동작을 시작한 버튼과 그 화면의 다른 실행 버튼은 끝날 때까지
//       잠근다. 같은 공통 위젯·패턴을 쓴다."
//
// 그리기 테스트: 아래 [_cases] 14가지(화면 × 누르는 버튼) × 폭 320·600·840·1280
// × 글자 배율 1.0·1.3 마다
// - 전제: 그 화면의 버튼(하나하나 열거)이 모두 눌린다
// - I/O(서버·프로필 DB·파일)를 붙잡아 둔 채 버튼을 누르면 열거한 버튼이 모두
//   비활성이고, 그 화면 안에 눌리는 잉크 요소가 하나도 없다
// - I/O를 풀어 주면 화면이 넘어갔거나, 남아 있으면 버튼이 모두 다시 눌린다
// - 그리기 오류(overflow)가 없다
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/feature/local/service/backup_file_service.dart';
import 'package:study_tracker/feature/local/service/sqlite_service.dart';
import 'package:study_tracker/feature/remote/provider/auth_provider.dart';
import 'package:study_tracker/feature/remote/service/auth_api_service.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';
import 'package:study_tracker/ui/pages/auth/onboarding_page.dart';
import 'package:study_tracker/ui/pages/settings/settings_pages.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

const _widths = [320.0, 600.0, 840.0, 1280.0];
const _scales = [1.0, 1.3];

/// I/O를 붙잡아 두는 문. [hold] 뒤의 서버·DB·파일 I/O는 [release]까지 기다린다.
class _Gate {
  Completer<void>? _c;
  void hold() => _c = Completer<void>();
  void release() {
    _c?.complete();
    _c = null;
  }

  Future<void> wait() async => _c?.future;
}

class _GatedDb extends SqliteService {
  _GatedDb(this.gate);
  final _Gate gate;

  @override
  Future<void> saveCollection(String collection, Object jsonEncodable) async {
    await gate.wait();
    return super.saveCollection(collection, jsonEncodable);
  }

  @override
  Future<void> clearAppData() async {
    await gate.wait();
    return super.clearAppData();
  }
}

class _GatedFiles extends BackupFileService {
  _GatedFiles(this.gate);
  final _Gate gate;

  @override
  Future<bool> save(String fileName, String text) async {
    await gate.wait();
    return true;
  }

  @override
  Future<String?> pickText() async {
    await gate.wait();
    return null;
  }
}

/// 약속(backend/README.md)대로 답하되 [gate]가 잡혀 있으면 기다리는 서버
MockClient _gatedServer(_Gate gate) => MockClient((req) async {
  await gate.wait();
  final path = req.url.path;
  if (path.endsWith('/auth/login')) {
    final id = (jsonDecode(req.body) as Map<String, dynamic>)['id'] as String;
    return http.Response(
      jsonEncode({
        'uuid': AuthApiService.offlineUuid('id', id),
        'nick': id,
        'token': 'fake-token',
      }),
      200,
    );
  }
  if (path.endsWith('/auth/signup')) return http.Response('{}', 201);
  if (path.endsWith('/sync/upload')) {
    return http.Response(jsonEncode({'revision': 1}), 200);
  }
  return http.Response('', 404);
});

Finder _btn(String text) => find.ancestor(
  of: find.text(text),
  matching: find.bySubtype<ButtonStyleButton>(),
);
Finder _ink(String text) => find.widgetWithText(InkWell, text);
Finder _tile(String text) => find.widgetWithText(ListTile, text);
final _backIcon = find.widgetWithIcon(IconButton, LucideIcons.chevronLeft);
final _onbPrev = find.byKey(const ValueKey('onb_prev'));
final _onbNext = find.byKey(const ValueKey('onb_next'));
Finder _field(String label) => find.widgetWithText(TextField, label);

bool _enabled(WidgetTester t, Finder f) {
  expect(f, findsOneWidget, reason: '$f');
  final w = t.widget(f);
  return switch (w) {
    ButtonStyleButton() => w.onPressed != null,
    IconButton() => w.onPressed != null,
    ListTile() => w.onTap != null,
    InkWell() => w.onTap != null,
    _ => throw StateError('버튼이 아님: $w'),
  };
}

typedef _Case = ({
  String name,
  Type page,
  bool loggedIn,
  void Function() open,
  Future<void> Function(WidgetTester t) prepare,
  Future<void> Function(WidgetTester t) press,
  Map<String, Finder> buttons,
});

Future<void> _none(WidgetTester t) async {}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

void _goLogin() => appRouter.go(AppPage.login.path);
void _goSignup() => appRouter.go(AppPage.signup.path);
void _pushProfile() => appRouter.push(AppPage.profile.path);
void _pushSync() => appRouter.push(AppPage.syncPage.path);
void _pushOnboarding() => appRouter.push(AppPage.onboarding.path);

final _loginButtons = <String, Finder>{
  '로그인': _btn('로그인'),
  '회원가입': _btn('회원가입'),
  '아이디·비밀번호 찾기': _btn('아이디·비밀번호 찾기'),
  'G': _ink('G'),
  'A': _ink('A'),
  'K': _ink('K'),
  '게스트로 시작하기': _btn('게스트로 시작하기'),
};
final _profileTiles = <String, Finder>{
  '뒤로': _backIcon,
  '나에게 맞추기': _tile('나에게 맞추기'),
  '동기부여 문구': _tile('동기부여 문구'),
  '설정': _tile('설정'),
  '데이터 초기화': _tile('데이터 초기화'),
};
final _profileGuest = {..._profileTiles, '로그인': _btn('로그인')};
final _profileUser = {
  ..._profileTiles,
  '동기화': _btn('동기화'),
  '로그아웃': _tile('로그아웃'),
};
final _syncGuest = <String, Finder>{
  '뒤로': _backIcon,
  '내보내기': _tile('내보내기'),
  '가져오기': _tile('가져오기'),
};
final _syncUser = {
  ..._syncGuest,
  '올리기': _ink('이 기기 → 서버'),
  '내려받기': _ink('서버 → 이 기기'),
};

Future<void> _pressReset(WidgetTester t) async {
  await _tap(t, _tile('데이터 초기화'));
  await AppHarness.settle(t);
  await t.tap(find.byKey(const ValueKey('profile_reset_confirm')));
}

final List<_Case> _cases = [
  (
    name: '로그인 화면: 로그인',
    page: LoginPage,
    loggedIn: false,
    open: _goLogin,
    prepare: (t) async {
      await t.enterText(_field('아이디'), 'lock_tester');
      await t.enterText(_field('비밀번호'), 'pw');
    },
    press: (t) => _tap(t, _btn('로그인')),
    buttons: _loginButtons,
  ),
  (
    name: '로그인 화면: 소셜(G)',
    page: LoginPage,
    loggedIn: false,
    open: _goLogin,
    prepare: _none,
    press: (t) => _tap(t, _ink('G')),
    buttons: _loginButtons,
  ),
  (
    name: '로그인 화면: 게스트로 시작하기',
    page: LoginPage,
    loggedIn: false,
    open: _goLogin,
    prepare: _none,
    press: (t) => _tap(t, _btn('게스트로 시작하기')),
    buttons: _loginButtons,
  ),
  (
    name: '회원가입 화면: 가입하고 시작하기',
    page: SignupPage,
    loggedIn: false,
    open: _goSignup,
    prepare: (t) async {
      await t.enterText(_field('아이디'), 'lock_new');
      await t.enterText(_field('비밀번호'), 'pw');
      await t.enterText(_field('비밀번호 확인'), 'pw');
    },
    press: (t) => _tap(t, _btn('가입하고 시작하기')),
    buttons: {'뒤로': _backIcon, '가입하고 시작하기': _btn('가입하고 시작하기')},
  ),
  (
    name: '나에게 맞추기: 대시보드로(저장)',
    page: OnboardingFitPage,
    loggedIn: false,
    open: _pushOnboarding,
    prepare: (t) async {
      for (var i = 0; i < 40 && find.text('대시보드로').evaluate().isEmpty; i++) {
        await t.tap(_onbNext);
        await AppHarness.settle(t);
      }
      expect(find.text('대시보드로'), findsOneWidget);
    },
    press: (t) => t.tap(_onbNext),
    buttons: {'이전': _onbPrev, '대시보드로': _onbNext},
  ),
  (
    name: '프로필(게스트): 데이터 초기화',
    page: ProfilePage,
    loggedIn: false,
    open: _pushProfile,
    prepare: _none,
    press: _pressReset,
    buttons: _profileGuest,
  ),
  (
    name: '프로필(계정): 데이터 초기화',
    page: ProfilePage,
    loggedIn: true,
    open: _pushProfile,
    prepare: _none,
    press: _pressReset,
    buttons: _profileUser,
  ),
  (
    name: '프로필(계정): 로그아웃',
    page: ProfilePage,
    loggedIn: true,
    open: _pushProfile,
    prepare: _none,
    press: (t) => _tap(t, _tile('로그아웃')),
    buttons: _profileUser,
  ),
  for (final (label, key) in const [
    ('올리기', '올리기'),
    ('내려받기', '내려받기'),
    ('내보내기', '내보내기'),
    ('가져오기', '가져오기'),
  ])
    (
      name: '동기화(계정): $label',
      page: SyncPage,
      loggedIn: true,
      open: _pushSync,
      prepare: _none,
      press: (t) => _tap(t, _syncUser[key]!),
      buttons: _syncUser,
    ),
  for (final label in const ['내보내기', '가져오기'])
    (
      name: '동기화(게스트): $label',
      page: SyncPage,
      loggedIn: false,
      open: _pushSync,
      prepare: _none,
      press: (t) => _tap(t, _syncGuest[label]!),
      buttons: _syncGuest,
    ),
];

void main() {
  tearDown(resetTestClock);

  test('열거한 경우는 14가지', () => expect(_cases.length, 14));

  for (final c in _cases) {
    for (final w in _widths) {
      for (final s in _scales) {
        testWidgets('${c.name}: I/O 중 버튼 잠김 w=${w.toInt()} s=$s', (t) async {
          t.platformDispatcher.textScaleFactorTestValue = s;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final gate = _Gate();
          final h = await AppHarness.launch(
            t,
            size: Size(w, 1100),
            overrides: [
              authApiServiceProvider.overrideWithValue(
                AuthApiService(client: _gatedServer(gate)),
              ),
              sqliteServiceProvider.overrideWithValue(_GatedDb(gate)),
              backupFileServiceProvider.overrideWithValue(_GatedFiles(gate)),
            ],
          );
          if (c.loggedIn) {
            await h.n.login(id: 'lock_tester', password: 'pw');
            await AppHarness.settle(t);
          }
          expect(h.st.user.isGuest, !c.loggedIn);
          c.open();
          await AppHarness.settle(t);
          final page = find.byType(c.page);
          expect(page, findsOneWidget);
          await c.prepare(t);
          await AppHarness.settle(t);

          // 전제: 열거한 버튼이 모두 눌린다
          for (final e in c.buttons.entries) {
            expect(_enabled(t, e.value), isTrue, reason: '전제 ${e.key}');
          }

          gate.hold();
          await c.press(t);
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));

          // I/O 중: 열거한 버튼 모두 비활성
          for (final e in c.buttons.entries) {
            expect(_enabled(t, e.value), isFalse, reason: 'I/O 중 ${e.key}');
          }
          if (c.page == OnboardingFitPage) {
            // 본문의 칩·입력은 통째로 막힌다
            final body = t.widget<AbsorbPointer>(
              find.byKey(const ValueKey('onb_body_lock')),
            );
            expect(body.absorbing, isTrue);
          } else {
            // 그 화면 안에 눌리는 잉크 요소가 하나도 없다
            final inks = t.widgetList<InkResponse>(
              find.descendant(
                of: page,
                matching: find.bySubtype<InkResponse>(),
              ),
            );
            expect(inks, isNotEmpty);
            expect(inks.where((i) => i.onTap != null), isEmpty);
          }
          expect(t.takeException(), isNull);

          gate.release();
          await AppHarness.settle(t);
          // 풀린 뒤: 화면이 넘어갔거나, 남아 있으면 모두 다시 눌린다
          if (page.evaluate().isNotEmpty) {
            for (final e in c.buttons.entries) {
              expect(_enabled(t, e.value), isTrue, reason: '풀린 뒤 ${e.key}');
            }
          }
          expect(t.takeException(), isNull);
          await h.dispose();
        });
      }
    }
  }
}
