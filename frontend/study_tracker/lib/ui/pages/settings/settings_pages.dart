import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/pomodoro_color_pair.dart';
import '../../widget/common/app_wheel_picker.dart';
import '../../widget/common/max_lines_formatter.dart';
import '../../widget/common/pomodoro_pair_editor.dart';
import '../tracker/widgets/tracker_visuals.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';
import '../../../models/sync_outcome.dart';
import '../../../feature/local/service/backup_file_service.dart';
import '../../../feature/local/provider/local_db_provider.dart';
import '../../widget/common/app_text_controller.dart';

/// ver.1.0.1 단일 통합 설정 화면:
/// 상단 칩(앱 전체, 대시보드, 플래너, 타이머, 리마인더)과 진입 앵커 자동 스크롤·강조 지원
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _appKey = GlobalKey();
  final _bandKey = GlobalKey();
  final _dashKey = GlobalKey();
  final _plannerKey = GlobalKey();
  final _timerKey = GlobalKey();
  final _reminderKey = GlobalKey();

  late TextEditingController _quoteCtrl;
  String? _flashedSection;

  @override
  void initState() {
    super.initState();
    _quoteCtrl = AppTextEditingController(
      text: ref.read(appStateProvider).motivationQuote,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = ref.read(appStateProvider).settingsAnchor;
      if (anchor != null) {
        _jumpToSection(anchor);
        ref.read(appStateProvider.notifier).setSettingsAnchor(null);
      }
    });
  }

  @override
  void dispose() {
    _quoteCtrl.dispose();
    super.dispose();
  }

  void _jumpToSection(String keyName) {
    final targetKey = switch (keyName) {
      'band' => _bandKey,
      'dash' => _dashKey,
      'planner' => _plannerKey,
      'timer' => _timerKey,
      'reminder' => _reminderKey,
      _ => _appKey,
    };
    final ctx = targetKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
      setState(() => _flashedSection = keyName);
      Future<void>.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _flashedSection = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text('설정'),
        actions: [
          IconButton(
            tooltip: '프로필',
            onPressed: () => context.push(AppPage.profile.path),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: st.user.isGuest ? c.surf2 : c.priC,
              child: Text(
                st.user.isGuest
                    ? 'G'
                    : st.user.nickname.characters.first.toUpperCase(),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: st.user.isGuest ? c.mute : c.priText,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              // 상단 고정 구역 이동 칩: 남으면 폭 전체에 고르게, 모자라면 가로 스크롤
              Builder(
                builder: (context) {
                  final chips = [
                    for (final entry in const [
                      ('app', '앱 전체'),
                      ('dash', '대시보드'),
                      ('planner', '플래너'),
                      ('timer', '타이머'),
                      ('reminder', '리마인더'),
                    ])
                      ActionChip(
                        side: BorderSide.none,
                        padding: EdgeInsets.zero,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                        visualDensity: VisualDensity.compact,
                        label: Text(entry.$2, maxLines: 1),
                        onPressed: () => _jumpToSection(entry.$1),
                      ),
                  ];
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    decoration: BoxDecoration(
                      color: c.bg,
                      border: Border(bottom: BorderSide(color: c.line)),
                    ),
                    child: ChipRow(spacing: 4, spread: true, children: chips),
                  );
                },
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1) 앱 전체 구역
                      _SectionContainer(
                        key: _appKey,
                        highlighted: _flashedSection == 'app',
                        title: '앱 전체',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('테마'),
                                SegmentedButton<ThemeSetting>(
                                  showSelectedIcon: false,
                                  style: const ButtonStyle(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  segments: [
                                    for (final t in ThemeSetting.values)
                                      ButtonSegment(
                                        value: t,
                                        label: Text(t.label),
                                      ),
                                  ],
                                  selected: {st.themeSetting},
                                  onSelectionChanged: (s) =>
                                      notifier.setThemeSetting(s.first),
                                ),
                              ],
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('복습 알림'),
                            subtitle: const Text(
                              '정한 간격에 OS 푸시 알림',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            value: st.pushReviewEnabled,
                            onChanged: (v) => notifier
                                .updateGeneralPlannerSettings(pushReview: v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('루틴 알림 (선택)'),
                            value: st.pushRoutineEnabled,
                            onChanged: (v) => notifier
                                .updateGeneralPlannerSettings(pushRoutine: v),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('동기화'),
                            subtitle: const Text(
                              '프로필의 동기화 화면 · 내보내기·가져오기 포함',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(
                              LucideIcons.chevronRight,
                              size: 18,
                            ),
                            onTap: () => context.push(AppPage.syncPage.path),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('기간 템플릿'),
                            subtitle: const Text('학기·방학 같은 한 주의 틀'),
                            trailing: const Icon(
                              LucideIcons.chevronRight,
                              size: 18,
                            ),
                            onTap: () {
                              notifier.navigateTo(
                                mainTab: .planner,
                                plannerSub: .templates,
                              );
                              context.pop();
                            },
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('나에게 맞추기'),
                            trailing: const Icon(
                              LucideIcons.chevronRight,
                              size: 18,
                            ),
                            onTap: () => context.push(AppPage.onboarding.path),
                          ),
                        ],
                      ),

                      // 동기부여 띠 편집 구역
                      _SectionContainer(
                        key: _bandKey,
                        highlighted: _flashedSection == 'band',
                        title: '동기부여 띠',
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('동기부여 띠 보이기'),
                            value: st.showMotivationBand,
                            onChanged: (v) =>
                                notifier.updateMotivationBand(visible: v),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _quoteCtrl,
                            minLines: 1,
                            maxLines: kMotivationMaxLines,
                            inputFormatters: const [MaxLinesInputFormatter()],
                            decoration: const InputDecoration(
                              labelText: '동기부여 문구',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          _SaveButtonRow(
                            enabled: _quoteCtrl.text != st.motivationQuote,
                            onSave: () {
                              notifier.updateMotivationBand(
                                quote: _quoteCtrl.text,
                              );
                              FocusScope.of(context).unfocus();
                              context.showAppSnackBar('문구를 저장했어요.');
                            },
                          ),
                        ],
                      ),

                      // 2) 대시보드 구역
                      _SectionContainer(
                        key: _dashKey,
                        highlighted: _flashedSection == 'dash',
                        title: '대시보드',
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('위젯 배치'),
                            subtitle: Text(
                              '배치된 위젯 ${st.dashboardWidgets.length}개',
                            ),
                            trailing: const Icon(
                              LucideIcons.chevronRight,
                              size: 18,
                            ),
                            onTap: () =>
                                context.push(AppPage.dashboardSettings.path),
                          ),
                        ],
                      ),

                      // 3) 플래너 구역
                      _SectionContainer(
                        key: _plannerKey,
                        highlighted: _flashedSection == 'planner',
                        title: '플래너',
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('주 시작 요일'),
                              DropdownButton<int>(
                                value: st.weekStartDay,
                                items: [
                                  for (final (i, w)
                                      in StudyDateUtils.weekdaysKo.indexed)
                                    DropdownMenuItem(
                                      value: i,
                                      child: Text('$w요일'),
                                    ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    notifier.updateGeneralPlannerSettings(
                                      weekStartDay: v,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '하루 시작 시각',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '이 시각 전 기록은 전날로 계산',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.mute,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: dayStartWheelWidth,
                                height: dayStartWheelHeight,
                                child: AppTimeWheel(
                                  key: const ValueKey('settings_day_start'),
                                  keyPrefix: 'settings_day_start',
                                  minuteOfDay: StudyDateUtils.parseMinutesOfDay(
                                    st.dayStartTime,
                                  ),
                                  onChanged: (m) =>
                                      notifier.updateGeneralPlannerSettings(
                                        dayStartTime:
                                            StudyDateUtils.formatMinutesOfDay(
                                              m,
                                            ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          // 라벨 + 세그먼트는 한 줄(좁으면 라벨이 말줄임).
                          LayoutBuilder(
                            builder: (context, cons) => Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    '∞ 보기 반 칸 모양',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // 세그먼트는 줄 폭의 2/3까지. 좁으면 칸이 줄고 글자가 말줄임.
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: cons.maxWidth * 2 / 3,
                                  ),
                                  child: SegmentedButton<BarPrecision>(
                                    showSelectedIcon: false,
                                    style: const ButtonStyle(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    segments: [
                                      for (final p in BarPrecision.values)
                                        ButtonSegment(
                                          value: p,
                                          label: Text(
                                            p.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    selected: {st.barPrecision},
                                    onSelectionChanged: (s) =>
                                        notifier.setBarPrecision(s.first),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // 4) 타이머 구역
                      _SectionContainer(
                        key: _timerKey,
                        highlighted: _flashedSection == 'timer',
                        title: '타이머',
                        children: [
                          _StepperRow(
                            label: '집중 시간 (기본값)',
                            valueText: '${st.defaultFocusMin}분',
                            onDec: () => notifier.updateTimerSettings(
                              focusMin: st.defaultFocusMin - 1,
                            ),
                            onInc: () => notifier.updateTimerSettings(
                              focusMin: st.defaultFocusMin + 1,
                            ),
                            onTapValue: () async {
                              final v = await showNumberInputDialog(
                                context,
                                title: '집중 시간 (기본값)',
                                initial: st.defaultFocusMin,
                                min: 5,
                                max: 180,
                              );
                              if (v != null) {
                                notifier.updateTimerSettings(focusMin: v);
                              }
                            },
                          ),
                          _StepperRow(
                            label: '휴식 시간 (기본값)',
                            valueText: '${st.defaultBreakMin}분',
                            onDec: () => notifier.updateTimerSettings(
                              breakMin: st.defaultBreakMin - 1,
                            ),
                            onInc: () => notifier.updateTimerSettings(
                              breakMin: st.defaultBreakMin + 1,
                            ),
                            onTapValue: () async {
                              final v = await showNumberInputDialog(
                                context,
                                title: '휴식 시간 (기본값)',
                                initial: st.defaultBreakMin,
                                min: 1,
                                max: 60,
                              );
                              if (v != null) {
                                notifier.updateTimerSettings(breakMin: v);
                              }
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    '휴식 없이 한 바퀴 (집중 + 휴식)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${st.defaultFocusMin + st.defaultBreakMin}분',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: c.mute,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    '휴식',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Switch(
                                  value: st.pomoBreak,
                                  onChanged: st.activeRun != null
                                      ? null
                                      : (v) => notifier.updateTimerSettings(
                                          pomoBreak: v,
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Flexible(child: Text('포모도로 색 쌍')),
                              IconButton(
                                tooltip: '새 색 쌍',
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    showPomodoroPairEditor(context),
                                icon: const Icon(LucideIcons.plus, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          ChipRow(
                            spacing: 8,
                            children: [
                              for (final pair in st.pomoPairs)
                                pair.builtIn
                                    ? ChoiceChip(
                                        avatar: _PairDots(pair: pair),
                                        label: Text(pair.name),
                                        showCheckmark: false,
                                        selected: st.pomoColorId == pair.id,
                                        onSelected: (_) =>
                                            notifier.updateTimerSettings(
                                              pomoColorId: pair.id,
                                            ),
                                      )
                                    // 직접 만든 쌍: 누르면 고르고 고치기 창, ×로 삭제
                                    : InputChip(
                                        avatar: _PairDots(pair: pair),
                                        label: Text(pair.name),
                                        showCheckmark: false,
                                        selected: st.pomoColorId == pair.id,
                                        onPressed: () {
                                          notifier.updateTimerSettings(
                                            pomoColorId: pair.id,
                                          );
                                          showPomodoroPairEditor(
                                            context,
                                            editing: pair,
                                          );
                                        },
                                        onDeleted: () =>
                                            _confirmDeletePair(context, pair),
                                      ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('아우라 발광'),
                            value: st.pomoAuraEnabled,
                            onChanged: (v) =>
                                notifier.updateTimerSettings(auraEnabled: v),
                          ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: PomodoroDiscWidget(
                                fraction: 0.35,
                                lap: 2,
                                isBreak: false,
                                stars: 2,
                                size: 170,
                                pair: st.pomoPair,
                                auraEnabled: st.pomoAuraEnabled,
                              ),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('전체 화면 꺼짐 방지'),
                            value: st.keepScreenAwake,
                            onChanged: (v) => notifier.updateTimerSettings(
                              keepScreenAwake: v,
                            ),
                          ),
                          // 라벨 + 세그먼트는 한 줄(좁으면 라벨이 말줄임).
                          LayoutBuilder(
                            builder: (context, cons) => Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    '숫자 표시 기본 스킨',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // 세그먼트는 줄 폭의 2/3까지. 좁으면 칸이 줄고 글자가 말줄임.
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: cons.maxWidth * 2 / 3,
                                  ),
                                  child: SegmentedButton<NumberSkin>(
                                    showSelectedIcon: false,
                                    style: const ButtonStyle(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    segments: [
                                      for (final sk in NumberSkin.values)
                                        ButtonSegment(
                                          value: sk,
                                          label: Text(
                                            sk.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    selected: {st.numberSkin},
                                    onSelectionChanged: (s) => notifier
                                        .updateTimerSettings(skin: s.first),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // 5) 리마인더 구역
                      _SectionContainer(
                        key: _reminderKey,
                        highlighted: _flashedSection == 'reminder',
                        title: '리마인더',
                        children: [
                          const Text('복습 기본 간격'),
                          const SizedBox(height: 6),
                          if (st.reviewIntervals.isEmpty)
                            Text(
                              '복습 알림이 작동하지 않아요',
                              style: TextStyle(fontSize: 12, color: c.mute),
                            )
                          else
                            ChipRow(
                              spacing: 6,
                              children: [
                                for (final d in st.reviewIntervals)
                                  InputChip(
                                    label: Text('$d일'),
                                    onDeleted: () =>
                                        notifier.updateReminderSettings(
                                          intervals: st.reviewIntervals
                                              .where((x) => x != d)
                                              .toList(),
                                        ),
                                  ),
                              ],
                            ),
                          const SizedBox(height: 8),
                          _NumberSaveField(
                            label: '간격 추가 (일)',
                            buttonLabel: '추가',
                            clearOnSave: true,
                            validate: (n) {
                              if (n <= 0) return '1일 이상으로 적어 주세요.';
                              if (st.reviewIntervals.contains(n)) {
                                return '이미 있는 간격이에요.';
                              }
                              return null;
                            },
                            onSave: (n) => notifier.updateReminderSettings(
                              intervals: [...st.reviewIntervals, n]..sort(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _StepperRow(
                            label: '연속 미루기 제한 횟수',
                            valueText: '${st.maxPostponements}번',
                            onDec: () => notifier.updateReminderSettings(
                              maxPostponements: st.maxPostponements - 1,
                            ),
                            onInc: () => notifier.updateReminderSettings(
                              maxPostponements: st.maxPostponements + 1,
                            ),
                            onTapValue: () async {
                              final v = await showNumberInputDialog(
                                context,
                                title: '연속 미루기 제한 횟수',
                                initial: st.maxPostponements,
                                min: 1,
                                max: 10,
                                unit: '번',
                              );
                              if (v != null) {
                                notifier.updateReminderSettings(
                                  maxPostponements: v,
                                );
                              }
                            },
                          ),
                          _StepperRow(
                            label: '미루거나 놓친 복습을 미루는 간격',
                            valueText: '${st.missDelayDays}일',
                            onDec: () => notifier.updateReminderSettings(
                              missDelayDays: st.missDelayDays - 1,
                            ),
                            onInc: () => notifier.updateReminderSettings(
                              missDelayDays: st.missDelayDays + 1,
                            ),
                            onTapValue: () async {
                              final v = await showNumberInputDialog(
                                context,
                                title: '미루거나 놓친 복습을 미루는 간격',
                                initial: st.missDelayDays,
                                min: 1,
                                max: 7,
                                unit: '일',
                              );
                              if (v != null) {
                                notifier.updateReminderSettings(
                                  missDelayDays: v,
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionContainer extends StatelessWidget {
  const _SectionContainer({
    super.key,
    required this.highlighted,
    required this.title,
    required this.children,
  });

  final bool highlighted;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted ? c.priC.withValues(alpha: 0.5) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: c.priText,
            ),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueText,
    required this.onDec,
    required this.onInc,
    this.onTapValue,
  });

  final String label;
  final String valueText;
  final VoidCallback onDec;
  final VoidCallback onInc;

  /// 있으면 숫자를 눌러 직접 입력할 수 있다.
  final VoidCallback? onTapValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDec,
                icon: const Icon(LucideIcons.minus, size: 16),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: onTapValue,
                child: SizedBox(
                  width: 56,
                  height: 36,
                  child: Center(
                    child: Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onInc,
                icon: const Icon(LucideIcons.plus, size: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 프로필 화면
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final isGuest = st.user.isGuest;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text('프로필'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: isGuest ? c.surf2 : c.priC,
                    child: Text(
                      isGuest
                          ? 'G'
                          : st.user.nickname.characters.first.toUpperCase(),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: isGuest ? c.mute : c.priText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isGuest ? '게스트' : st.user.nickname,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          isGuest
                              ? '이 기기(guest.db)에만 저장돼요. 로그인하면 지금까지의 기록이 계정에 합쳐져요.'
                              : [
                                  if (st.user.email.isNotEmpty) st.user.email,
                                  st.user.syncText,
                                ].join(' · '),
                          style: TextStyle(fontSize: 12.5, color: c.mute),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: isGuest
                    ? FilledButton(
                        onPressed: () => context.push(AppPage.login.path),
                        child: const Text('로그인'),
                      )
                    : FilledButton.icon(
                        onPressed: () => context.push(AppPage.syncPage.path),
                        icon: const Icon(LucideIcons.refreshCw, size: 18),
                        label: const Text('동기화'),
                      ),
              ),
              const SizedBox(height: 20),
              Text(
                '맞추기',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.priText,
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('나에게 맞추기'),
                subtitle: const Text('처음에 했던 설정을 다시 해요'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => context.push(AppPage.onboarding.path),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('동기부여 문구'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () {
                  notifier.setSettingsAnchor('band');
                  context.push(AppPage.settings.path);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('설정'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => context.push(AppPage.settings.path),
              ),
              ListTile(
                key: const ValueKey('profile_reset_data'),
                contentPadding: EdgeInsets.zero,
                title: Text('데이터 초기화', style: TextStyle(color: c.need)),
                subtitle: const Text(
                  '이 프로필의 모든 데이터를 지워요',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(LucideIcons.rotateCcw, size: 18),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('데이터를 모두 지울까요?'),
                      content: AllowWrap(
                        child: Text(
                          isGuest
                              ? '이 기기의 게스트 데이터(노드, 계획, 기록, 루틴, 복습, 회고, 설정)와 백업 스냅샷을 지워요. 되돌릴 수 없어요.'
                              : '이 계정의 이 기기 데이터(노드, 계획, 기록, 루틴, 복습, 회고, 설정)와 백업 스냅샷을 지워요. 로그인은 그대로예요. 되돌릴 수 없어요.',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('취소'),
                        ),
                        FilledButton(
                          key: const ValueKey('profile_reset_confirm'),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('지우기'),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await notifier.resetAppData();
                  if (context.mounted) {
                    context.showAppSnackBar('데이터를 지웠어요.');
                  }
                },
              ),
              if (!isGuest) ...[
                const SizedBox(height: 16),
                Text(
                  '계정',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.priText,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('로그아웃', style: TextStyle(color: c.need)),
                  onTap: () async {
                    await notifier.logout();
                    if (context.mounted) {
                      context.go(AppPage.login.path);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 동기화 및 SQLite DB 백업 화면
class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key});

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  bool _uploading = false;
  bool _downloading = false;

  bool get _busy => _uploading || _downloading;

  Future<void> _handleUpload() async {
    setState(() => _uploading = true);
    final out = await ref.read(appStateProvider.notifier).uploadToServer();
    if (!mounted) return;
    setState(() => _uploading = false);
    await _show(out);
  }

  Future<void> _handleDownload() async {
    setState(() => _downloading = true);
    final out = await ref.read(appStateProvider.notifier).downloadFromServer();
    if (!mounted) return;
    setState(() => _downloading = false);
    await _show(out);
  }

  /// 결과를 알린다. 충돌이면(마지막 동기화 뒤에 양쪽이 다 바뀜) 어느 쪽을 쓸지 묻는다.
  Future<void> _show(SyncOutcome out) async {
    switch (out) {
      case SyncDone(:final message) || SyncFailed(:final message):
        context.showAppSnackBar(message);
      case SyncConflict():
        final keepDevice = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('어느 쪽을 쓸까요?'),
            content: const AllowWrap(
              child: Text(
                '마지막 동기화 뒤에 이 기기와 서버가 둘 다 바뀌었어요. 고르지 않은 쪽의 변경은 사라져요.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('취소'),
              ),
              OutlinedButton(
                key: const ValueKey('sync_use_server'),
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('서버 것 쓰기'),
              ),
              FilledButton(
                key: const ValueKey('sync_use_device'),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('이 기기 것 쓰기'),
              ),
            ],
          ),
        );
        if (keepDevice == null || !mounted) return;
        final n = ref.read(appStateProvider.notifier);
        setState(() => keepDevice ? _uploading = true : _downloading = true);
        final resolved = keepDevice
            ? await n.uploadToServer(force: true)
            : await n.downloadFromServer(force: true);
        if (!mounted) return;
        setState(() => _uploading = _downloading = false);
        await _show(resolved);
    }
  }

  Future<void> _handleImport() async {
    final String? text;
    try {
      text = await ref.read(backupFileServiceProvider).pickText();
    } catch (_) {
      if (mounted) context.showAppSnackBar('파일을 열지 못했어요.');
      return;
    }
    if (text == null || !mounted) return;
    final db = ref.read(sqliteServiceProvider).currentDbFileName;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('백업 파일로 바꿀까요?'),
        content: AllowWrap(
          child: Text(
            '지금 프로필($db)의 앱 데이터(노드·계획·기록·루틴·설정)를 고른 파일 내용으로 바꿔요. 지금 데이터는 남지 않아요. 계정 정보는 그대로예요.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            key: const ValueKey('import_confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('바꾸기'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final msg = await ref.read(appStateProvider.notifier).importBackup(text);
    if (mounted) context.showAppSnackBar(msg);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final isGuest = st.user.isGuest;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text('동기화'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
            children: [
              if (isGuest)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.surf,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AllowWrap(
                    child: Text(
                      '게스트는 서버와 동기화할 수 없어요. 로그인하면 쓸 수 있어요. 내보내기·가져오기는 게스트도 돼요.',
                      style: TextStyle(fontSize: 13.5, color: c.mute),
                    ),
                  ),
                )
              else ...[
                Text(
                  '자동 동기화는 없어요. 필요할 때 직접 올리거나 내려받아요.',
                  style: TextStyle(fontSize: 13.5, color: c.mute),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _busy ? null : _handleUpload,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: c.surf,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: c.line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(LucideIcons.upload, color: c.priText),
                              const SizedBox(height: 8),
                              Text(
                                _uploading ? '올리는 중…' : '올리기',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                              Text(
                                '이 기기 → 서버',
                                style: TextStyle(fontSize: 12, color: c.mute),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _busy ? null : _handleDownload,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: c.surf,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: c.line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(LucideIcons.download, color: c.priText),
                              const SizedBox(height: 8),
                              Text(
                                _downloading ? '확인 중…' : '내려받기',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                              Text(
                                '서버 → 이 기기',
                                style: TextStyle(fontSize: 12, color: c.mute),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Text(
                '백업',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.priText,
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('내보내기'),
                subtitle: Text(
                  '내 SQLite DB(${isGuest ? 'guest.db' : 'user_${st.user.uuid}.db'})의 내용을 파일로 저장',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () async {
                  final msg = await ref
                      .read(appStateProvider.notifier)
                      .exportBackup();
                  if (context.mounted) context.showAppSnackBar(msg);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('가져오기'),
                subtitle: const Text('내보낸 DB 파일로 되돌리기'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: _busy ? null : _handleImport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 입력칸 아래 오른쪽 '저장' 버튼. 값이 바뀌었을 때만 누를 수 있다.
class _SaveButtonRow extends StatelessWidget {
  const _SaveButtonRow({required this.enabled, required this.onSave});

  final bool enabled;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Padding(
      padding: const EdgeInsets.only(top: 6),
      child: FilledButton.tonal(
        onPressed: enabled ? onSave : null,
        child: const Text('저장'),
      ),
    ),
  );
}

/// 숫자 키보드 입력칸 + 저장(또는 추가) 버튼. 버튼을 눌러야 반영된다.
class _NumberSaveField extends StatefulWidget {
  const _NumberSaveField({
    required this.label,
    required this.validate,
    required this.onSave,
    this.buttonLabel = '저장',
    this.clearOnSave = false,
  });

  final String label;
  final String buttonLabel;
  final bool clearOnSave;

  /// 잘못된 값이면 보여 줄 문구, 괜찮으면 null.
  final String? Function(int value) validate;
  final ValueChanged<int> onSave;

  @override
  State<_NumberSaveField> createState() => _NumberSaveFieldState();
}

class _NumberSaveFieldState extends State<_NumberSaveField> {
  final _ctrl = AppTextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  int? get _value => int.tryParse(_ctrl.text.trim());

  bool get _changed => _value != null;

  void _save() {
    final v = _value;
    if (v == null) return;
    final err = widget.validate(v);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    widget.onSave(v);
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      if (widget.clearOnSave) _ctrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: _ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: widget.label,
              errorText: _error,
              errorMaxLines: 1,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _save(),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: FilledButton.tonal(
            onPressed: _changed ? _save : null,
            child: Text(widget.buttonLabel),
          ),
        ),
      ],
    ),
  );
}

/// 숫자 입력 창. 기존 값이 들어 있고 커서는 끝에 있다.
/// 저장하면 값을, 취소하면 null을 돌려준다.
Future<int?> showNumberInputDialog(
  BuildContext context, {
  required String title,
  required int initial,
  required int min,
  required int max,
  String unit = '분',
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _NumberInputDialog(
      title: title,
      initial: initial,
      min: min,
      max: max,
      unit: unit,
    ),
  );
}

class _NumberInputDialog extends StatefulWidget {
  const _NumberInputDialog({
    required this.title,
    required this.initial,
    required this.min,
    required this.max,
    required this.unit,
  });

  final String title;
  final int initial;
  final int min;
  final int max;
  final String unit;

  @override
  State<_NumberInputDialog> createState() => _NumberInputDialogState();
}

class _NumberInputDialogState extends State<_NumberInputDialog> {
  late final _ctrl = AppTextEditingController.fromValue(
    TextEditingValue(
      text: '${widget.initial}',
      selection: TextSelection.collapsed(offset: '${widget.initial}'.length),
    ),
  );
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final v = int.tryParse(_ctrl.text.trim());
    if (v == null || v < widget.min || v > widget.max) {
      setState(
        () => _error = '${widget.min}~${widget.max}${widget.unit} 사이로 적어 주세요.',
      );
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    content: TextField(
      controller: _ctrl,
      autofocus: true,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        suffixText: widget.unit,
        errorText: _error,
        errorMaxLines: 1,
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('취소'),
      ),
      FilledButton(onPressed: _save, child: const Text('저장')),
    ],
  );
}

/// 칩 아이콘 칸의 두 색 점(메인·서브)
class _PairDots extends StatelessWidget {
  const _PairDots({required this.pair});

  final PomodoroColorPair pair;

  @override
  Widget build(BuildContext context) => FittedBox(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 6, backgroundColor: pair.main),
        const SizedBox(width: 2),
        CircleAvatar(radius: 6, backgroundColor: pair.sub),
      ],
    ),
  );
}

Future<void> _confirmDeletePair(
  BuildContext context,
  PomodoroColorPair pair,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text("'${pair.name}' 색 쌍을 지울까요?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('지우기'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    ProviderScope.containerOf(
      context,
    ).read(appStateProvider.notifier).deletePomoPair(pair.id);
  }
}
