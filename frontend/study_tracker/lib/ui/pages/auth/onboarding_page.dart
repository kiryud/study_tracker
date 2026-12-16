// '나에게 맞추기'(초기 설정, issues_1208 O). 설정 단계마다 (1) 그 값이 쓰이는
// 실제 화면의 작은 미리보기, (2) 지금 정하는 것 한 줄, (3) 기본값이 채워진
// 입력을 둔다. 값은 끝에서 한 번에 저장한다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/area_color.dart';
import '../../../models/node_tree.dart';
import '../../../models/pomodoro_color_pair.dart';
import '../../widget/common/io_lock.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/app_date_time_picker.dart';
import '../../widget/common/app_wheel_picker.dart';
import '../../widget/common/color_choice.dart';
import '../../widget/common/node_color.dart';
import '../../widget/common/help_texts.dart';
import '../../widget/common/max_lines_formatter.dart';
import '../../widget/common/motivation_band.dart';
import '../../widget/common/nav_icons.dart';
import '../../widget/common/nav_tab_bar.dart';
import '../../widget/common/preview_frame.dart';
import '../analysis/analysis_page.dart';
import '../dashboard/dashboard_page.dart';
import '../planner/planner_page.dart';
import '../planner/views/tree_row.dart';
import '../reminder/reminder_page.dart';
import '../tracker/tracker_page.dart';
import '../tracker/widgets/tracker_visuals.dart';
import '../../widget/common/app_text_controller.dart';
import '../../widget/common/pomodoro_cycle_bars.dart';
import '../../widget/common/app_select.dart';

/// '이 앱은 이렇게 써요' 페이지 하나: 탭 아이콘·이름, 한 줄, 실제 화면 미리보기
typedef TourPage = ({MainNavTab tab, String text, Widget Function() preview});

/// '이 앱은 이렇게 써요' 페이지 목록. 이 목록의 순서가 화면 순서이고, 항목을
/// 더하거나 빼려면 이 목록만 고친다(issues_1208 O-8, 순서 미정: 사용자 결정 대기).
final List<TourPage> onboardingTourPages = [
  (tab: .planner, text: tourPlannerHelp, preview: () => const PlannerPage()),
  (tab: .tracker, text: tourTrackerHelp, preview: () => const TrackerPage()),
  (tab: .analysis, text: tourAnalysisHelp, preview: () => const AnalysisPage()),
  (tab: .reminder, text: tourReminderHelp, preview: () => const ReminderPage()),
];

enum _Step {
  tour('이 앱은 이렇게 써요'),
  theme('화면 테마'),
  week('한 주와 하루의 경계'),
  area('첫 영역 만들기'),
  measure('측정 방식'),
  pomo('포모도로'),
  rev('복습 간격'),
  band('공부하는 이유');

  const _Step(this.title);
  final String title;
}

/// ver.1.0.1 '나에게 맞추기'
class OnboardingFitPage extends ConsumerStatefulWidget {
  const OnboardingFitPage({super.key});

  @override
  ConsumerState<OnboardingFitPage> createState() => _OnboardingFitPageState();
}

class _OnboardingFitPageState extends ConsumerState<OnboardingFitPage>
    with IoLock {
  /// 미리보기 칸 높이: 본문 높이의 몫
  static const double _previewShare = 0.36;

  /// 시각 휠 높이(세 줄)

  /// 실제 화면 미리보기의 창 크기(폰 세로)
  static const Size _phone = Size(390, 760);

  _Step _step = _Step.tour;
  int _tour = 0;
  TrackerSubTab _measure = .pomo;

  // 기본값은 지금 설정에서 채운다(issues_1208 O-2)
  late ThemeSetting _theme;
  late int _weekStart;
  late String _dayStart;
  final _areaCtrl = AppTextEditingController();
  final _kidCtrl = AppTextEditingController();

  /// 하위 입력칸 포커스: Enter로 넣은 뒤에도 그대로 두어 다음 하위를 바로
  /// 친다(issues_1208b AV)
  final _kidFocus = FocusNode();

  /// 지금 만드는 영역의 하위: 이름과 따로 정한 색(null이면 영역 색을 따름)
  final List<({String name, String? colorHex})> _kids = [];

  /// 고른 영역 색(null이면 다른 영역과 겹치지 않게 자동)
  String? _areaHex;

  /// 미리보기에서 펼친 기존 노드
  final Set<String> _openExisting = {};
  final _previewScroll = ScrollController();
  late final TextEditingController _focusCtrl;
  late final TextEditingController _breakCtrl;
  late final TextEditingController _revCtrl;
  late final List<TextEditingController> _bandCtrls;

  @override
  void initState() {
    super.initState();
    final st = ref.read(appStateProvider);
    _theme = st.themeSetting;
    _weekStart = st.weekStartDay;
    _dayStart = st.dayStartTime;
    _focusCtrl = AppTextEditingController(text: '${st.defaultFocusMin}');
    _breakCtrl = AppTextEditingController(text: '${st.defaultBreakMin}');
    _revCtrl = AppTextEditingController(text: st.reviewIntervals.join(', '));
    final lines = limitLines(st.motivationQuote).split('\n');
    _bandCtrls = [
      for (var i = 0; i < kMotivationMaxLines; i++)
        AppTextEditingController(text: lines.elementAtOrNull(i)),
    ];
  }

  @override
  void dispose() {
    _kidFocus.dispose();
    for (final ctl in [
      _areaCtrl,
      _kidCtrl,
      _focusCtrl,
      _breakCtrl,
      _revCtrl,
      ..._bandCtrls,
    ]) {
      ctl.dispose();
    }
    _previewScroll.dispose();
    super.dispose();
  }

  bool get _isLast => _step == _Step.values.last;

  int? get _focusMin => _positive(_focusCtrl.text);
  int? get _breakMin => _positive(_breakCtrl.text);

  static int? _positive(String s) {
    final n = int.tryParse(s.trim());
    return n != null && n > 0 ? n : null;
  }

  List<int> get _intervals => [
    for (final s in _revCtrl.text.split(',')) ?_positive(s),
  ];

  /// 비우지 않은 줄만 위에서부터
  String get _quote => [
    for (final c in _bandCtrls)
      if (c.text.trim().isNotEmpty) c.text.trim(),
  ].join('\n');

  /// 이 단계에서 넣을 수 있는 하위 수(issues_1208b AY). 더 넣는 것은 영역 관리에서
  static const maxKids = 3;

  bool get _kidsFull => _kids.length >= maxKids;

  void _addKid() {
    final name = _kidCtrl.text.trim();
    if (name.isEmpty || _kidsFull) return;
    setState(() {
      if (!_kids.any((k) => k.name == name)) {
        _kids.add((name: name, colorHex: null));
      }
      _kidCtrl.clear();
    });
    // 다 차서 입력칸이 꺼지면 포커스를 놓는다(꺼진 칸 대신 영역 이름 칸으로
    // 포커스가 옮겨 가 다음 글자가 영역 이름을 덮어쓰지 않게)
    if (_kidsFull) FocusScope.of(context).unfocus();
    // 새로 넣은 줄이 보이게 미리보기를 아래로
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_previewScroll.hasClients) return;
      _previewScroll.animateTo(
        _previewScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  /// 같은 이름의 기존 영역(있으면 새로 만들지 않고 그 영역에 하위를 붙인다)
  TreeNode? _sameRoot(AppState st) {
    final area = _areaCtrl.text.trim();
    return st.tree.roots
        .where((r) => !r.isExpired && r.name == area)
        .firstOrNull;
  }

  /// 지금 만드는 영역의 색: 같은 이름의 기존 영역이면 그 색, 아니면 고른 색,
  /// 안 골랐으면 다른 영역 색과 겹치지 않는 팔레트 색
  String _areaColorHex(AppState st) {
    final same = _sameRoot(st);
    if (same != null) {
      return same.colorHex ?? colorToHex(AppColors.areaFallback);
    }
    return _areaHex ??
        autoAreaColorHex(AppColors.areaPaletteHex, [
          for (final r in st.tree.roots) r.colorHex,
        ]);
  }

  Future<void> _pickKidColor(int i, String areaHex) async {
    final k = _kids[i];
    final h = await showColorChoiceDialog(
      context,
      title: '${k.name} 색',
      selectedHex: k.colorHex ?? areaHex,
      keyPrefix: 'kid_color',
    );
    if (h == null || !mounted) return;
    setState(() => _kids[i] = (name: k.name, colorHex: h));
  }

  void _skipTour() => setState(() => _tour = onboardingTourPages.length - 1);

  Future<void> _next() async {
    if (_step == _Step.tour && _tour < onboardingTourPages.length - 1) {
      setState(() => _tour++);
      return;
    }
    if (!_isLast) {
      setState(() => _step = _Step.values[_step.index + 1]);
      return;
    }
    // 아직 칩으로 넣지 않은 하위 이름도 함께
    _addKid();
    final areaHex = _areaColorHex(ref.read(appStateProvider));
    // 저장(프로필 DB)을 기다리는 동안 이전·다음 버튼을 잠근다([IoLock])
    await runLocked(() async {
      await ref
          .read(appStateProvider.notifier)
          .applyOnboardingSettings(
            theme: _theme,
            weekStart: _weekStart,
            dayStart: _dayStart,
            firstAreaName: _areaCtrl.text,
            firstAreaColorHex: areaHex,
            firstAreaChildren: _kids,
            focusMin: _focusMin,
            breakMin: _breakMin,
            reviewIntervals: _intervals.isEmpty ? null : _intervals,
            motivationQuote: _quote,
          );
      if (!mounted) return;
      context.go(AppPage.home.path);
    });
  }

  /// 이전으로 갈 수 있으면 그 동작, 없으면 null(첫 실행의 첫 화면)
  VoidCallback? get _back {
    if (_step == _Step.tour && _tour > 0) {
      return () => setState(() => _tour--);
    }
    if (_step != _Step.tour) {
      return () => setState(() {
        _step = _Step.values[_step.index - 1];
        if (_step == _Step.tour) _tour = onboardingTourPages.length - 1;
      });
    }
    // 설정 등에서 들어왔으면 첫 화면에서도 온 곳으로 돌아간다. 첫 실행(로그인
    // 뒤 go로 진입)이면 돌아갈 곳이 없어 숨긴다.
    if (context.canPop()) return () => context.pop();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final steps = _Step.values;
    final back = _back;
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: c.bg,
      // 안전 영역: 스크롤 본문은 화면 끝까지, 인셋은 안쪽 여백과 버튼 줄로 피한다
      body: LayoutBuilder(
        builder: (context, cons) {
          final previewH = cons.maxHeight * _previewShare;
          return Column(
            children: [
              Expanded(
                // 저장을 기다리는 동안은 본문의 칩·입력도 누르지 못한다
                child: AbsorbPointer(
                  key: const ValueKey('onb_body_lock'),
                  absorbing: ioBusy,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      24 + pad.left,
                      24 + pad.top,
                      24 + pad.right,
                      16,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                for (final (i, _) in steps.indexed)
                                  Expanded(
                                    child: Container(
                                      height: 4,
                                      margin: EdgeInsets.only(
                                        right: i == steps.length - 1 ? 0 : 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: i <= _step.index
                                            ? c.pri
                                            : c.surf2,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '나에게 맞추기 · ${_step.index + 1}/${steps.length}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: c.mute),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _step.title,
                              key: const ValueKey('onb_title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ..._body(previewH),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24 + pad.left,
                  8,
                  24 + pad.right,
                  12 + pad.bottom,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Row(
                      children: [
                        if (back != null)
                          TextButton(
                            key: const ValueKey('onb_prev'),
                            onPressed: unlessBusy(back),
                            child: const Text('이전', maxLines: 1),
                          ),
                        const Spacer(),
                        FilledButton(
                          key: const ValueKey('onb_next'),
                          onPressed: unlessBusy(_next),
                          child: Text(_isLast ? '대시보드로' : '다음', maxLines: 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 단계 본문: 미리보기 → 지금 정하는 것 → 입력
  List<Widget> _body(double previewH) {
    final st = ref.watch(appStateProvider);
    Widget preview(Widget child) => SizedBox(
      key: const ValueKey('onb_preview'),
      height: previewH,
      child: Center(child: child),
    );
    switch (_step) {
      case _Step.tour:
        return _tourBody(previewH);
      case _Step.theme:
        return [
          preview(
            Theme(
              data: _themeData(context),
              child: const PreviewFrame(
                width: 390,
                height: 330,
                child: DashboardPage(),
              ),
            ),
          ),
          _Purpose(onboardingStepHelp['theme']!),
          SegmentedButton<ThemeSetting>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: .system,
                label: Text(
                  '기기 설정',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment(
                value: .light,
                label: Text('밝게', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              ButtonSegment(
                value: .dark,
                label: Text(
                  '어둡게',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            selected: {_theme},
            onSelectionChanged: (s) => setState(() => _theme = s.first),
          ),
        ];
      case _Step.week:
        final today = st.todayIndex;
        final first = today - ((today % 7) - _weekStart + 7) % 7;
        const cell = 44.0;
        return [
          preview(
            PreviewFrame(
              width: cell * 7 + 16,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CalendarWeekdayRow(
                      st: st,
                      weekStart: _weekStart,
                      cellWidth: cell,
                    ),
                    CalendarWeekRow(
                      st: st,
                      firstDay: first,
                      cellWidth: cell,
                      rowHeight: cell,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _Purpose(onboardingStepHelp['week']!),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppSelect<int>(
                  key: const ValueKey('onb_week_start'),
                  value: _weekStart,
                  label: '주 시작 요일',
                  items: [
                    for (final (i, w) in StudyDateUtils.weekdaysKo.indexed)
                      (i, '$w요일'),
                  ],
                  onChanged: (v) => setState(() => _weekStart = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: '하루 시작 시각',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                  ),
                  child: SizedBox(
                    height: AppWheelPicker.wheelHeight,
                    child: AppTimeWheel(
                      key: const ValueKey('onb_day_start'),
                      keyPrefix: 'onb_day_start',
                      minuteOfDay: StudyDateUtils.parseMinutesOfDay(_dayStart),
                      onChanged: (m) => setState(
                        () => _dayStart = StudyDateUtils.formatMinutesOfDay(m),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ];
      case _Step.area:
        return _areaBody(st, previewH);
      case _Step.measure:
        return _measureBody(st, preview);
      case _Step.pomo:
        final f = _focusMin ?? st.defaultFocusMin;
        final b = _breakMin ?? st.defaultBreakMin;
        return [
          // 한 사이클 가로 막대(휴식 켬·끔, issues_1208b AH). 누를 수 없다.
          preview(
            IgnorePointer(
              child: PomodoroCycleBars(
                focusMin: f,
                breakMin: b,
                main: st.pomoPair.main,
                sub: st.pomoPair.sub,
              ),
            ),
          ),
          _Purpose(onboardingStepHelp['pomo']!),
          Row(
            children: [
              Expanded(
                child: _NumberField(
                  key: const ValueKey('onb_focus'),
                  controller: _focusCtrl,
                  label: '집중',
                  unit: '분',
                  onChanged: () => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NumberField(
                  key: const ValueKey('onb_break'),
                  controller: _breakCtrl,
                  label: '휴식',
                  unit: '분',
                  onChanged: () => setState(() {}),
                ),
              ),
            ],
          ),
        ];
      case _Step.rev:
        final iv = _intervals.isEmpty ? st.reviewIntervals : _intervals;
        final c = context.colors;
        var due = st.todayIndex;
        return [
          preview(
            PreviewFrame(
              width: 390,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, d) in iv.indexed)
                    ReviewRow(
                      color: c.pri,
                      title: onboardingReviewPreviewTitle,
                      notes: [
                        (text: '${i + 1}회차', warn: false),
                        (
                          text: StudyDateUtils.formatMonthDayWeek(due += d),
                          warn: false,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          _Purpose(onboardingStepHelp['rev']!),
          TextField(
            key: const ValueKey('onb_rev'),
            controller: _revCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: '간격 (쉼표로)',
              suffixText: '일',
              border: OutlineInputBorder(),
            ),
          ),
        ];
      case _Step.band:
        return [
          preview(
            PreviewFrame(
              width: 390,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.topCenter,
                  // 비우면 안 보임(대시보드와 같은 규칙)
                  child: _quote.isEmpty
                      ? const SizedBox.shrink()
                      : MotivationBand(quote: _quote),
                ),
              ),
            ),
          ),
          _Purpose(onboardingStepHelp['band']!),
          for (final (i, ctl) in _bandCtrls.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                key: ValueKey('onb_band_$i'),
                controller: ctl,
                maxLines: 1,
                onChanged: (_) => setState(() {}),
                style: motivationLineStyle(context, i),
                decoration: InputDecoration(
                  labelText: '${i + 1}줄',
                  // 힌트는 첫 줄에 한 줄만(설정 입력칸과 같은 문장)
                  hintText: i == 0 ? motivationQuoteHint : null,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  filled: true,
                  fillColor: context.colors.priC,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
        ];
    }
  }

  ThemeData _themeData(BuildContext context) {
    final dark = switch (_theme) {
      .light => false,
      .dark => true,
      .system => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return dark ? AppTheme.dark : AppTheme.light;
  }

  List<Widget> _tourBody(double previewH) {
    final c = context.colors;
    final page = onboardingTourPages[_tour];
    final last = _tour == onboardingTourPages.length - 1;
    return [
      Row(
        children: [
          Icon(mainTabIcon(page.tab), size: 20, color: c.pri),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              page.tab.label,
              key: const ValueKey('onb_tour_name'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      SizedBox(
        key: const ValueKey('onb_preview'),
        height: previewH,
        child: Center(
          child: PreviewFrame(
            width: _phone.width,
            height: _phone.height,
            child: page.preview(),
          ),
        ),
      ),
      const SizedBox(height: 12),
      AllowWrap(
        child: Text(
          page.text,
          style: TextStyle(fontSize: 14, height: 1.55, color: c.ink),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          for (final (i, _) in onboardingTourPages.indexed)
            Container(
              key: ValueKey('onb_tour_dot_$i'),
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == _tour ? c.pri : c.surf2,
              ),
            ),
          const Spacer(),
          if (!last)
            TextButton(
              key: const ValueKey('onb_skip'),
              onPressed: _skipTour,
              child: const Text('건너뛰기', maxLines: 1),
            ),
        ],
      ),
    ];
  }

  /// 첫 영역 단계(issues_1208b AG). 미리보기는 입력과 바로 연동하고, 기존
  /// 영역은 흐린 글자로 펼쳐 볼 수만 있다. 미리보기 높이는 화면 비율로 고정이라
  /// 하위가 늘어도 아래 입력칸 자리는 그대로이고, 넘치면 미리보기 안에서만
  /// 스크롤한다.
  List<Widget> _areaBody(AppState st, double previewH) {
    final c = context.colors;
    final area = _areaCtrl.text.trim();
    final areaHex = _areaColorHex(st);
    final areaColor = AppColors.parseHex(areaHex);
    final same = _sameRoot(st);

    Iterable<Widget> existing(TreeNode n, int depth) sync* {
      final kids = [
        for (final k in st.tree.kidsOf(n.id))
          if (!k.isExpired) k,
      ];
      final open = _openExisting.contains(n.id);
      yield TreeRow(
        key: ValueKey('onb_exist_${n.id}'),
        depth: depth,
        color: n.isRoot
            ? areaColorOf(st, n.name)
            : nodeDotColor(st, n.id) ?? AppColors.areaFallback,
        title: n.name,
        strong: n.isRoot,
        dimmed: true,
        expanded: kids.isEmpty ? null : open,
        onToggle: () => setState(() {
          if (!_openExisting.remove(n.id)) _openExisting.add(n.id);
        }),
      );
      if (open) {
        for (final k in kids) {
          yield* existing(k, depth + 1);
        }
      }
    }

    final rows = <Widget>[
      for (final r in st.tree.roots)
        if (!r.isExpired && r.id != same?.id) ...existing(r, 0),
      if (area.isNotEmpty) ...[
        TreeRow(
          key: const ValueKey('onb_new_area'),
          depth: 0,
          color: areaColor,
          title: area,
          strong: true,
          expanded: _kids.isEmpty ? null : true,
        ),
        for (final (i, k) in _kids.indexed)
          TreeRow(
            key: ValueKey('onb_kid_row_$i'),
            depth: 1,
            color: k.colorHex == null
                ? areaColor
                : AppColors.parseHex(k.colorHex!),
            title: k.name,
            dotKey: ValueKey('onb_kid_dot_$i'),
            onTapDot: () => _pickKidColor(i, areaHex),
            trailing: [
              IconButton(
                key: ValueKey('onb_kid_del_$i'),
                tooltip: '빼기',
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                onPressed: () => setState(() => _kids.removeAt(i)),
                icon: Icon(LucideIcons.x, size: 16, color: c.mute),
              ),
            ],
          ),
      ],
    ];
    return [
      Container(
        key: const ValueKey('onb_preview'),
        height: previewH,
        decoration: BoxDecoration(
          color: c.surf,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          key: const ValueKey('onb_area_preview_list'),
          controller: _previewScroll,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: rows,
        ),
      ),
      _Purpose(onboardingStepHelp['area']!),
      TextField(
        key: const ValueKey('onb_area_name'),
        controller: _areaCtrl,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: '영역 이름',
          hintText: '예: 건강',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      ColorChoiceRow(
        key: const ValueKey('onb_area_color'),
        keyPrefix: 'onb_area_color',
        selectedHex: areaHex,
        // 같은 이름의 기존 영역에 붙일 때는 그 영역 색 그대로
        onPick: same != null ? null : (h) => setState(() => _areaHex = h),
      ),
      const SizedBox(height: 12),
      AllowWrap(
        child: Text(
          onboardingAreaKidsHelp,
          style: TextStyle(fontSize: 13, height: 1.5, color: c.mute),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('onb_kid_input'),
              controller: _kidCtrl,
              focusNode: _kidFocus,
              enabled: area.isNotEmpty && !_kidsFull,
              // 기본 동작(제출하면 포커스를 놓음) 대신 포커스를 유지한다
              onEditingComplete: () {},
              onSubmitted: (_) {
                _addKid();
                if (!_kidsFull) _kidFocus.requestFocus();
              },
              decoration: const InputDecoration(
                labelText: '하위 노드 (선택)',
                hintText: '예: 운동',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            key: const ValueKey('onb_kid_add'),
            tooltip: '하위 노드 넣기',
            onPressed: area.isEmpty || _kidsFull ? null : _addKid,
            icon: const Icon(LucideIcons.plus, size: 18),
          ),
        ],
      ),
      // 하위를 다 넣으면 입력칸 아래 회색 한 줄 안내(지우면 사라진다)
      if (_kidsFull)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            onboardingKidsLimitNote,
            key: const ValueKey('onb_kid_limit'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: c.mute),
          ),
        ),
    ];
  }

  /// 측정 방식 단계: 고르는 값이 없어 '지금 정하는 것' 상자는 없다
  /// (issues_1208b AZ-8). 탭마다 설명 문장만.
  List<Widget> _measureBody(AppState st, Widget Function(Widget) preview) {
    final c = context.colors;
    const modes = [
      TrackerSubTab.pomo,
      TrackerSubTab.stopwatch,
      TrackerSubTab.exam,
    ];
    Widget clockFrame(Widget clock) => PreviewFrame(
      width: 240,
      height: 240,
      child: Padding(padding: const EdgeInsets.all(8), child: clock),
    );
    final frame = switch (_measure) {
      .pomo => clockFrame(
        PomodoroDiscWidget(
          fraction: 0,
          lap: 1,
          isBreak: false,
          stars: 0,
          size: 240,
          pair: st.pomoPair,
          auraEnabled: st.pomoAuraEnabled,
        ),
      ),
      // 시험은 트래커 시험 화면 전체(고른 템플릿의 1교시 시작 상태)를 폰 화면
      // 크기로 그려 축소한다
      .exam => PreviewFrame(
        key: const ValueKey('onb_exam_preview'),
        width: _phone.width,
        height: _phone.height,
        child: ExamTimerView.preview(previewTemplate: st.selectedExamTemplate),
      ),
      _ => clockFrame(
        Center(
          child: FittedBox(
            child: DigitalClockDisplay(
              text: StudyDateUtils.formatClockSeconds(0),
              skin: st.numberSkin,
            ),
          ),
        ),
      ),
    };
    return [
      NavCapsuleBar(
        items: [
          for (final m in modes)
            NavTabItem(
              icon: trackerSubIcon(m),
              label: m.label,
              selected: _measure == m,
              onTap: () => setState(() => _measure = m),
            ),
        ],
      ),
      preview(frame),
      const SizedBox(height: 12),
      AllowWrap(
        child: Text(
          switch (_measure) {
            .pomo => measurePomoHelp,
            .exam => measureExamHelp,
            _ => measureStopwatchHelp,
          },
          key: const ValueKey('onb_measure_help'),
          style: TextStyle(fontSize: 14, height: 1.55, color: c.ink),
        ),
      ),
    ];
  }
}

/// 미리보기 아래 "지금 정하는 것" 한 줄(안내 문단이라 줄바꿈 허용)
class _Purpose extends StatelessWidget {
  const _Purpose(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surf,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '지금 정하는 것',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c.priText,
            ),
          ),
          const SizedBox(height: 4),
          AllowWrap(
            child: Text(
              text,
              key: const ValueKey('onb_purpose'),
              style: TextStyle(fontSize: 14, height: 1.5, color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// 숫자 입력(단위는 칸 안 오른쪽)
class _NumberField extends StatelessWidget {
  const _NumberField({
    super.key,
    required this.controller,
    required this.label,
    required this.unit,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String unit;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(
      labelText: label,
      suffixText: unit,
      border: const OutlineInputBorder(),
    ),
  );
}
