import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/models/result.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../widget/common/max_lines_formatter.dart';
import '../../widget/common/allow_wrap.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _idCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_busy) return;
    setState(() => _busy = true);
    final res = await ref
        .read(appStateProvider.notifier)
        .login(id: _idCtrl.text, password: _pwCtrl.text);
    if (!mounted) return;
    setState(() => _busy = false);

    if (res is Failure<UserAccount>) {
      context.showAppSnackBar(res.message);
      return;
    }
    context.go(AppPage.onboarding.path);
  }

  Future<void> _handleSocial(String providerName) async {
    await ref.read(appStateProvider.notifier).socialLogin(providerName);
    if (!mounted) return;
    context.showAppSnackBar('$providerName 인증 화면에서 돌아왔어요.');
    context.go(AppPage.onboarding.path);
  }

  Future<void> _handleGuest() async {
    await ref.read(appStateProvider.notifier).continueAsGuest();
    if (!mounted) return;
    context.go(AppPage.onboarding.path);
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
                      onPressed: _busy ? null : _handleLogin,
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
                          onPressed: () => context.push(AppPage.signup.path),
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
                          onPressed: () =>
                              context.push(AppPage.findAccount.path),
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
                        ('G', '구글'),
                        ('A', '애플'),
                        ('K', '카카오'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _handleSocial(entry.$2),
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
                                entry.$1,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: c.ink,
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
                      onPressed: _handleGuest,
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

class _SignupPageState extends ConsumerState<SignupPage> {
  final _idCtrl = TextEditingController();
  final _nickCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _pwConfirmCtrl = TextEditingController();

  @override
  void dispose() {
    _idCtrl.dispose();
    _nickCtrl.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _pwConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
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
    context.go(AppPage.onboarding.path);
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
                      onPressed: _submit,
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
  final _emailCtrl = TextEditingController();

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

/// ver.1.0.1 '나에게 맞추기' (초기 설정 + 방법론 튜토리얼 7단계)
class OnboardingFitPage extends ConsumerStatefulWidget {
  const OnboardingFitPage({super.key});

  @override
  ConsumerState<OnboardingFitPage> createState() => _OnboardingFitPageState();
}

class _OnboardingFitPageState extends ConsumerState<OnboardingFitPage> {
  int _step = 0;

  ThemeSetting _theme = .system;
  // 주 시작 요일·하루 시작 시각은 설정과 같은 선택지에서 고른다
  late int _weekStart = ref.read(appStateProvider).weekStartDay;
  late String _dayStart = ref.read(appStateProvider).dayStartTime;
  final _areaCtrl = TextEditingController();
  final _focusCtrl = TextEditingController();
  final _breakCtrl = TextEditingController();
  final _revCtrl = TextEditingController();
  final _quoteCtrl = TextEditingController();

  static const _steps = <({String title, List<String> desc, String? key})>[
    (
      title: '이 앱은 이렇게 써요',
      desc: [
        '막히거나 계획이 틀어졌을 때, 내가 해온 것을 보고 "이유가 있었구나"를 확인하게 해 주는 기록 앱이에요.',
        '모든 것을 기록하고, 숫자는 그대로 두고 옆에 사유를 달아요. 앱은 판단하지 않고 보여주기만 해요.',
      ],
      key: null,
    ),
    (
      title: '화면 테마',
      desc: ['밝은 화면과 어두운 화면 중 고르거나, 기기 설정을 따라가요.'],
      key: 'theme',
    ),
    (
      title: '한 주와 하루의 경계',
      desc: ['플래너의 달력은 주 단위로 봐요. 한 주를 무슨 요일에 시작할지, 밤늦게 한 공부를 어느 날로 셀지 정해요.'],
      key: 'week',
    ),
    (
      title: '첫 영역 만들기',
      desc: [
        '영역은 가장 큰 묶음이에요. 수능 같은 시험을 영역으로 두는 걸 권해요. 그 아래 과목과 공부 대상을 나중에 영역 관리에서 늘려요.',
      ],
      key: 'area',
    ),
    (
      title: '포모도로',
      desc: ['트래커의 포모도로는 숫자 없이 원판으로 보여줘요. 집중과 휴식 시간을 정해요. 나중에 설정에서 바꿀 수 있어요.'],
      key: 'pomo',
    ),
    (title: '복습 간격', desc: ['리마인더의 복습은 등록한 뒤 정한 간격마다 다시 알려줘요.'], key: 'rev'),
    (
      title: '공부하는 이유',
      desc: ['대시보드 맨 위 띠에 보일 문구예요. 계획이 흔들릴 때 다시 보게 돼요.'],
      key: 'band',
    ),
  ];

  @override
  void dispose() {
    _areaCtrl.dispose();
    _focusCtrl.dispose();
    _breakCtrl.dispose();
    _revCtrl.dispose();
    _quoteCtrl.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_step < _steps.length - 1) {
      setState(() => _step++);
      return;
    }

    final intervals = _revCtrl.text
        .split(',')
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .where((n) => n > 0)
        .toList();

    await ref
        .read(appStateProvider.notifier)
        .applyOnboardingSettings(
          theme: _theme,
          weekStart: _weekStart,
          dayStart: _dayStart,
          firstAreaName: _areaCtrl.text,
          focusMin: int.tryParse(_focusCtrl.text.trim()),
          breakMin: int.tryParse(_breakCtrl.text.trim()),
          reviewIntervals: intervals.isEmpty ? null : intervals,
          motivationQuote: _quoteCtrl.text,
        );
    if (!mounted) return;
    context.go(AppPage.home.path);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cur = _steps[_step];
    final isLast = _step == _steps.length - 1;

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
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: List.generate(_steps.length, (i) {
                      return Expanded(
                        child: Container(
                          height: 4,
                          margin: EdgeInsets.only(
                            right: i == _steps.length - 1 ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            color: i <= _step ? c.pri : c.surf2,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '나에게 맞추기 · ${_step + 1}/${_steps.length}',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cur.title,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: c.surf,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final d in cur.desc)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AllowWrap(
                              child: Text(
                                d,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.55,
                                  color: c.ink,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildControl(cur.key),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_step > 0)
                        TextButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('이전'),
                        )
                      // 설정 등에서 들어왔으면 첫 단계에서도 온 곳으로 돌아간다.
                      // 첫 실행(로그인 뒤 go로 진입)이면 돌아갈 곳이 없어 숨긴다.
                      else if (context.canPop())
                        TextButton(
                          onPressed: () => context.pop(),
                          child: const Text('이전'),
                        )
                      else
                        const SizedBox.shrink(),
                      FilledButton(
                        onPressed: _next,
                        child: Text(isLast ? '대시보드로' : '다음'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControl(String? key) {
    switch (key) {
      case 'theme':
        return SegmentedButton<ThemeSetting>(
          segments: const [
            ButtonSegment(value: .system, label: Text('기기 설정')),
            ButtonSegment(value: .light, label: Text('밝게')),
            ButtonSegment(value: .dark, label: Text('어둡게')),
          ],
          selected: {_theme},
          onSelectionChanged: (s) => setState(() => _theme = s.first),
        );
      case 'week':
        return Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _weekStart,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: '주 시작 요일',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final (i, w) in StudyDateUtils.weekdaysKo.indexed)
                    DropdownMenuItem(value: i, child: Text('$w요일')),
                ],
                onChanged: (v) => setState(() => _weekStart = v ?? _weekStart),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _dayStart,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: '하루 시작 시각',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final t in AppState.dayStartChoices)
                    DropdownMenuItem(value: t, child: Text(t)),
                ],
                onChanged: (v) => setState(() => _dayStart = v ?? _dayStart),
              ),
            ),
          ],
        );
      case 'area':
        return TextField(
          controller: _areaCtrl,
          decoration: const InputDecoration(
            labelText: '영역 이름',
            hintText: '수능',
            border: OutlineInputBorder(),
          ),
        );
      case 'pomo':
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: _focusCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '집중 (분)',
                  hintText: '25',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _breakCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '휴식 (분)',
                  hintText: '5',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        );
      case 'rev':
        return TextField(
          controller: _revCtrl,
          decoration: const InputDecoration(
            labelText: '간격 (일, 쉼표로)',
            hintText: '1, 3, 7',
            border: OutlineInputBorder(),
          ),
        );
      case 'band':
        return TextField(
          controller: _quoteCtrl,
          minLines: 1,
          maxLines: kMotivationMaxLines,
          inputFormatters: const [MaxLinesInputFormatter()],
          decoration: const InputDecoration(
            labelText: '문구',
            hintText: '천천히 가도 멈추지만 않으면 된다.',
            border: OutlineInputBorder(),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
