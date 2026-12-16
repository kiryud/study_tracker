import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/models/result.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/domain_models.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/app_text_controller.dart';
import '../../widget/common/io_lock.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> with IoLock {
  final _idCtrl = AppTextEditingController();
  final _pwCtrl = AppTextEditingController();

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  // 서버·프로필 DB를 기다리는 동안 이 화면의 버튼을 모두 잠근다([IoLock])
  Future<void> _handleLogin() => runLocked(() async {
    final res = await ref
        .read(appStateProvider.notifier)
        .login(id: _idCtrl.text, password: _pwCtrl.text);
    if (!mounted) return;

    if (res is Failure<UserAccount>) {
      context.showAppSnackBar(res.message);
      return;
    }
    // 이미 있는 계정: 나에게 맞추기 없이 대시보드로
    context.go(AppPage.home.path);
  });

  /// 소셜 아이콘(G·A·K)을 눌렀을 때. 소셜 인증이 아직 서버와 이어져 있지 않아
  /// 계정을 만들지 않고 알리기만 한다(spec/decisions.md 2026-12-16 로그인,
  /// 페이지와 연결 (최신) "소셜 로그인 아이콘").
  void _handleSocialUnsupported() => context.showAppSnackBar('지금은 지원하지 않아요.');

  // 지금은 어디서도 부르지 않는다(2026-12-16). 소셜 아이콘이 서버 인증 없이 기기
  // 안에 계정을 만들던 경로라 끊었다. 소셜 로그인을 서버에 붙일 때 아이콘의
  // onTap을 다시 이 함수로 돌린다.
  // ignore: unused_element
  Future<void> _handleSocial(String providerName) => runLocked(() async {
    await ref.read(appStateProvider.notifier).socialLogin(providerName);
    if (!mounted) return;
    context.showAppSnackBar('$providerName 인증 화면에서 돌아왔어요.');
    _goAfterSignIn(context, ref);
  });

  Future<void> _handleGuest() => runLocked(() async {
    await ref.read(appStateProvider.notifier).continueAsGuest();
    if (!mounted) return;
    _goAfterSignIn(context, ref);
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      // 안전 영역: 스크롤 본문은 화면 끝까지, 인셋은 안쪽 여백으로 피한다
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 32,
          ).add(MediaQuery.paddingOf(context)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: c.pri,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(LucideIcons.timer, size: 34, color: c.onPri),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'study_tracker',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '내가 해온 것을 보고, 이유를 남기는 기록',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: c.mute),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _idCtrl,
                    decoration: const InputDecoration(
                      labelText: '아이디',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _pwCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: '비밀번호',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _handleLogin(),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: unlessBusy(_handleLogin),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.pri,
                        foregroundColor: c.onPri,
                      ),
                      child: const Text('로그인'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: TextButton(
                          onPressed: unlessBusy(
                            () => context.push(AppPage.signup.path),
                          ),
                          child: const Text(
                            '회원가입',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Text('·', style: TextStyle(color: c.mute)),
                      Flexible(
                        child: TextButton(
                          onPressed: unlessBusy(
                            () => context.push(AppPage.findAccount.path),
                          ),
                          child: const Text(
                            '아이디·비밀번호 찾기',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(child: Divider(color: c.line)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '또는',
                            style: TextStyle(fontSize: 12, color: c.mute),
                          ),
                        ),
                        Expanded(child: Divider(color: c.line)),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final entry in const [
                        'G', // 구글
                        'A', // 애플
                        'K', // 카카오
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: unlessBusy(_handleSocialUnsupported),
                            child: Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: c.line),
                                color: c.bg,
                              ),
                              child: Text(
                                entry,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  // 지원하지 않는 동안은 회색 글자
                                  color: c.mute,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 46,
                    child: TextButton(
                      onPressed: unlessBusy(_handleGuest),
                      child: const Text('게스트로 시작하기'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> with IoLock {
  final _idCtrl = AppTextEditingController();
  final _nickCtrl = AppTextEditingController();
  final _emailCtrl = AppTextEditingController();
  final _pwCtrl = AppTextEditingController();
  final _pwConfirmCtrl = AppTextEditingController();

  @override
  void dispose() {
    _idCtrl.dispose();
    _nickCtrl.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _pwConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() => runLocked(() async {
    if (_idCtrl.text.trim().isEmpty || _pwCtrl.text.isEmpty) {
      context.showAppSnackBar('아이디와 비밀번호를 적어 주세요.');
      return;
    }
    if (_pwCtrl.text != _pwConfirmCtrl.text) {
      context.showAppSnackBar('비밀번호가 서로 달라요.');
      return;
    }
    final res = await ref
        .read(appStateProvider.notifier)
        .signup(
          id: _idCtrl.text,
          nickname: _nickCtrl.text,
          password: _pwCtrl.text,
          email: _emailCtrl.text,
        );
    if (!mounted) return;
    if (res is Failure<UserAccount>) {
      context.showAppSnackBar(res.message);
      return;
    }
    // 새 계정: 나에게 맞추기부터
    context.go(AppPage.onboarding.path);
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      // 안전 영역: 스크롤 본문은 화면 끝까지, 인셋은 안쪽 여백으로 피한다
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ).add(MediaQuery.paddingOf(context)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(LucideIcons.chevronLeft),
                      onPressed: unlessBusy(() => context.pop()),
                    ),
                  ),
                  Text(
                    '회원가입',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _idCtrl,
                    decoration: const InputDecoration(
                      labelText: '아이디',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nickCtrl,
                    decoration: const InputDecoration(
                      labelText: '닉네임 (선택)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: '이메일 (찾기용)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pwCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: '비밀번호',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pwConfirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: '비밀번호 확인',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: unlessBusy(_submit),
                      child: const Text('가입하고 시작하기'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FindAccountPage extends StatefulWidget {
  const FindAccountPage({super.key});

  @override
  State<FindAccountPage> createState() => _FindAccountPageState();
}

class _FindAccountPageState extends State<FindAccountPage> {
  final _emailCtrl = AppTextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      // 안전 영역: 스크롤 본문은 화면 끝까지, 인셋은 안쪽 여백으로 피한다
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ).add(MediaQuery.paddingOf(context)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(LucideIcons.chevronLeft),
                      onPressed: () => context.pop(),
                    ),
                  ),
                  Text(
                    '아이디·비밀번호 찾기',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  AllowWrap(
                    child: Text(
                      '가입할 때 적은 이메일로 아이디와 비밀번호 재설정 링크를 보내요.',
                      style: TextStyle(fontSize: 14, color: c.mute),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: '이메일',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: () {
                        context.showAppSnackBar('메일을 보냈어요. 확인한 뒤 다시 로그인해 주세요.');
                        context.pop();
                      },
                      child: const Text('보내기'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 소셜·게스트로 들어간 뒤: 이 기기에서 나에게 맞추기를 아직 마치지 않았으면
/// 맞추기로, 마쳤으면 바로 대시보드로(페이지와 연결 '첫 실행 흐름': 두 번째부터는
/// 바로 대시보드). 아이디 로그인은 늘 대시보드, 가입은 늘 맞추기로 간다.
void _goAfterSignIn(BuildContext context, WidgetRef ref) {
  final done = ref.read(appStateProvider).hasCompletedOnboarding;
  context.go(done ? AppPage.home.path : AppPage.onboarding.path);
}
