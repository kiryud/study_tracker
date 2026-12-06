import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../feature/timer/provider/timer_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../../models/seed_data.dart';
import '../../widget/common/custom_input_scaffold.dart';
import '../../widget/common/node_picker_sheet.dart';
import 'widgets/tracker_visuals.dart';
import '../../widget/common/pomodoro_pair_editor.dart';
import '../../widget/common/nav_tab_bar.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';

class TrackerPage extends ConsumerStatefulWidget {
  const TrackerPage({super.key});

  @override
  ConsumerState<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends ConsumerState<TrackerPage> {
  bool _creatingExamTemplate = false;

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appStateProvider);

    if (_creatingExamTemplate) {
      return _CreateExamTemplateScreen(
        onExit: () => setState(() => _creatingExamTemplate = false),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: switch (st.trackerSubTab) {
            .timer => const _NormalTimerView(),
            .exam => _ExamTimerView(
              onCreateTemplate: () =>
                  setState(() => _creatingExamTemplate = true),
            ),
            .log => const _TrackerLogView(),
          },
        ),
        if (st.pendingStopResult != null)
          Positioned.fill(
            child: _StopResultSheetOverlay(result: st.pendingStopResult!),
          ),
      ],
    );
  }
}

class _NormalTimerView extends ConsumerWidget {
  const _NormalTimerView();

  Future<void> _showSkinPicker(
    BuildContext context,
    WidgetRef ref,
    NumberSkin current,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final c = ctx.colors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: c.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  '숫자 표시',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
                AllowWrap(child: Text(
                  '모양만 바뀌고 기록에는 영향이 없어요. 서식과 꾸미기는 설정에서 더 다뤄요.',
                  style: TextStyle(fontSize: 13, color: c.mute),
                )),
                const SizedBox(height: 14),
                for (final skin in NumberSkin.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        ref.read(appStateProvider.notifier).setNumberSkin(skin);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: current == skin ? c.pri : c.line,
                            width: current == skin ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DigitalClockDisplay(
                              text: '25:00',
                              skin: skin,
                              large: false,
                            ),
                            Text(
                              skin.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static IconData _methodIcon(TimerMethod m) => switch (m) {
    .pomo => LucideIcons.clock,
    .down => LucideIcons.hourglass,
    .up => LucideIcons.timer,
  };

  /// 포모도로 색 시트: 색 쌍마다 미리보기 원판과 이름. 누르면 바로 적용하고 닫힌다.
  Future<void> _showPomoColorSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final c = ctx.colors;
          final st = ref.watch(appStateProvider);
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: c.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '포모도로 색',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '새 색 쌍',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => showPomodoroPairEditor(ctx),
                          icon: const Icon(LucideIcons.plus, size: 20),
                        ),
                      ],
                    ),
                    AllowWrap(child: Text(
                      '모양만 바뀌고 기록에는 영향이 없어요. 측정 중에도 바꿀 수 있어요.',
                      style: TextStyle(fontSize: 13, color: c.mute),
                    )),
                    const SizedBox(height: 14),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final pair in st.pomoPairs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  ref
                                      .read(appStateProvider.notifier)
                                      .updateTimerSettings(
                                        pomoColorId: pair.id,
                                      );
                                  Navigator.of(ctx).pop();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: st.pomoColorId == pair.id
                                          ? c.pri
                                          : c.line,
                                      width: st.pomoColorId == pair.id ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      PomodoroPairPreview(
                                        main: pair.main,
                                        sub: pair.sub,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          pair.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: c.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final timerSvc = ref.watch(timerServiceProvider);
    final isPhone = context.bodyWindowSize.isCompact;
    final run = st.activeRun;

    final (focusMin, breakMin, _) = timerSvc.resolveFocusBreak(
      target: st.trackerTarget,
      lanes: st.lanes,
      areaTimers: st.areaTimers,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );

    final computed = timerSvc.computeView(
      method: st.timerMethod,
      pomoMode: st.pomoMode,
      countdownMinutes: st.countdownMinutes,
      run: run,
      nowMs: st.nowEpochMs,
      effectiveFocusMin: focusMin,
      effectiveBreakMin: breakMin,
    );

    final visualSize = isPhone ? 260.0 : 320.0;
    final target = st.trackerTarget;
    final targetColor = target == null
        ? c.line
        : (target.laneId != null
              ? AppColors.parseHex(
                  st.laneById(target.laneId)?.colorHex ?? '#3150D0',
                )
              : AppColors.areaColor(target.area ?? ''));

    final targetSubText = target == null
        ? '눌러서 대상 고르기 · 멈출 때 정해도 돼요'
        : (target.barId != null
              ? '계획: ${st.bars.where((b) => b.id == target.barId).firstOrNull?.title ?? ''}'
              : (target.todayTitle != null
                    ? '오늘: ${target.todayTitle}'
                    : '계획 연결 없음'));

    return Column(
      children: [
        // 상단 미니 내비: 포모도로 | 카운트다운 | 카운트업 (측정 중에는 전환 막음)
        NavTabBar(
          items: [
            for (final m in TimerMethod.values)
              NavTabItem(
                icon: _methodIcon(m),
                label: m.label,
                selected: st.timerMethod == m,
                onTap: () {
                  if (run != null) {
                    context.showAppSnackBar(
                      '측정 중에는 방식을 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.',
                    );
                  } else {
                    notifier.setTimerMethod(m);
                  }
                },
              ),
          ],
        ),

        Expanded(
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        children: [
                          // 대상 고르기 + 팔레트 + 전체화면 + 설정
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () async {
                                    if (run != null) {
                                      context.showAppSnackBar(
                                        '측정 중에는 대상을 바꿀 수 없어요.',
                                      );
                                      return;
                                    }
                                    final picked = await showNodePickerSheet(
                                      context,
                                    );
                                    if (picked != null) {
                                      notifier.setTrackerTarget(picked);
                                    }
                                  },
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 56,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.surf,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: c.line),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: targetColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                st.formatTargetPath(target),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: c.ink,
                                                ),
                                              ),
                                              Text(
                                                targetSubText,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: c.mute,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          run != null
                                              ? LucideIcons.lock
                                              : LucideIcons.chevronRight,
                                          size: 16,
                                          color: c.mute,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              // 포모도로: 색 쌍 시트, 카운트다운·업: 숫자 표시 시트.
                              // 측정 중에도 바꿀 수 있다(모양만 바뀜).
                              IconButton(
                                tooltip: st.timerMethod == .pomo
                                    ? '포모도로 색 바꾸기'
                                    : '숫자 표시 바꾸기',
                                onPressed: () => st.timerMethod == .pomo
                                    ? _showPomoColorSheet(context)
                                    : _showSkinPicker(
                                        context,
                                        ref,
                                        st.numberSkin,
                                      ),
                                icon: Icon(
                                  LucideIcons.palette,
                                  size: 21,
                                  color: c.ink,
                                ),
                              ),
                              IconButton(
                                tooltip: '전체 화면',
                                onPressed: () =>
                                    notifier.setTimerFullscreen(true),
                                icon: Icon(
                                  LucideIcons.maximize2,
                                  size: 20,
                                  color: c.ink,
                                ),
                              ),
                              IconButton(
                                tooltip: '타이머 설정',
                                onPressed: () {
                                  notifier.setSettingsAnchor('timer');
                                  context.push(AppPage.settings.path);
                                },
                                icon: Icon(
                                  LucideIcons.settings,
                                  size: 20,
                                  color: c.ink,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 시계 영역 (방식 전환 시 위아래로 흔들리지 않도록 고정 높이 유지)
                          // 받은 폭보다 크지 않게 (최대 260/320)
                          LayoutBuilder(
                            builder: (context, cons) {
                              final vs = math.min(visualSize, cons.maxWidth);
                              return SizedBox(
                                height: vs,
                                child: Center(
                                  child: st.timerMethod == .pomo
                                      ? PomodoroDiscWidget(
                                          fraction: computed.fraction,
                                          lap: computed.lap,
                                          isBreak: computed.isBreak,
                                          stars: computed.stars,
                                          size: vs,
                                          pair: st.pomoPair,
                                          auraEnabled: st.pomoAuraEnabled,
                                        )
                                      : FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: DigitalClockDisplay(
                                            text: computed.displayClock,
                                            skin: st.numberSkin,
                                            large: true,
                                          ),
                                        ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),

                          // 고정 40dp 옵션 바 (포모도로: 사이클|무중단 동일 폭, 카운트다운: -10|-|N분|+|+10)
                          SizedBox(
                            height: 40,
                            child: Center(
                              child: _buildFixedHeightOptionRow(
                                context,
                                c,
                                st,
                                notifier,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // 조작 버튼 (정지 / 시작·일시정지 / 하위 대상 동시 측정)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _CircleActionBtn(
                                size: 56,
                                backgroundColor: c.surf2,
                                foregroundColor: c.ink,
                                enabled: run != null,
                                icon: LucideIcons.square,
                                tooltip: '정지',
                                onTap: notifier.stopActiveTimer,
                              ),
                              const SizedBox(width: 22),
                              _CircleActionBtn(
                                size: 80,
                                backgroundColor: c.pri,
                                foregroundColor: c.onPri,
                                enabled: true,
                                icon: (run == null || run.paused)
                                    ? LucideIcons.play
                                    : LucideIcons.pause,
                                iconSize: 32,
                                tooltip: (run == null || run.paused)
                                    ? '시작'
                                    : '일시정지',
                                onTap: notifier.startOrTogglePauseTimer,
                              ),
                              const SizedBox(width: 22),
                              _CircleActionBtn(
                                size: 56,
                                backgroundColor: c.surf2,
                                foregroundColor: c.ink,
                                enabled:
                                    run != null &&
                                    target != null &&
                                    target.area != null &&
                                    target.laneId == null,
                                icon: LucideIcons.layers,
                                tooltip: '하위 대상 동시 측정',
                                onTap: () async {
                                  final child = await showNodePickerSheet(
                                    context,
                                    title: '하위 대상 더하기',
                                    allowParentArea: false,
                                    allowPlanLink: false,
                                    restrictToParentArea: target?.area,
                                  );
                                  if (!context.mounted || child?.laneId == null) {
                                    return;
                                  }
                                  final ok = notifier.addHierarchicalChildTimer(
                                    child!.laneId!,
                                  );
                                  if (!ok) {
                                    context.showAppSnackBar(
                                      '${st.formatTargetPath(target)} 아래 대상만 더할 수 있어요.',
                                    );
                                  }
                                },
                              ),
                            ],
                          ),

                          // 계층 동시 타이머 활성 자식 목록
                          if (run != null && run.children.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '동시에 재는 하위 대상',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.mute,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (final (idx, kid) in run.children.indexed)
                              _buildChildTimerRow(c, st, run, kid, idx, notifier),
                          ],

                          // 스마트폰 하단 서브 페이지 빠른 이동 링크
                          if (isPhone) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      notifier.setTrackerSubTab(.exam),
                                  child: const Text('시험 타이머'),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () =>
                                      notifier.setTrackerSubTab(.log),
                                  child: const Text('기록 보기'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 태블릿 오른쪽 '오늘 측정' 패널 (사이드바 아이콘으로 접기·펼치기 상태 저장)
              if (!isPhone) _buildTabletTodayPanel(context, c, st, notifier),
            ],
          ),
        ),
      ],
    );
  }

  /// ver.1.0.1:
  /// - 포모도로 모드 버튼(사이클 | 무중단)은 두 칸 동일 폭 + 좌우 여백으로 글자 잘림 방지
  /// - 카운트다운 시간은 −10 | − | N분 | + | +10 (측정 중에는 숨기되 높이는 유지)
  Widget _buildFixedHeightOptionRow(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    if (st.timerMethod == .pomo) {
      return Container(
        width: 196,
        height: 34,
        decoration: BoxDecoration(
          color: c.surf,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            for (final mode in PomodoroMode.values)
              Expanded(
                child: InkWell(
                  onTap: () {
                    if (st.activeRun != null) {
                      context.showAppSnackBar(
                        '측정 중에는 모드를 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.',
                      );
                    } else {
                      notifier.setPomodoroMode(mode);
                    }
                  },
                  child: Container(
                    alignment: Alignment.center,
                    color: st.pomoMode == mode ? c.pri : Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      mode.label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: st.pomoMode == mode ? c.onPri : c.ink,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (st.timerMethod == .down) {
      return Visibility(
        visible: st.activeRun == null,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: Container(
          height: 36,
          decoration: BoxDecoration(
            color: c.surf,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepperCell(
                label: '−10',
                enabled: st.countdownMinutes > 1,
                onTap: () => notifier.adjustCountdownMinutes(-10),
              ),
              Container(width: 1, height: 36, color: c.line),
              _StepperCell(
                label: '−',
                enabled: st.countdownMinutes > 1,
                onTap: () => notifier.adjustCountdownMinutes(-1),
              ),
              Container(width: 1, height: 36, color: c.line),
              SizedBox(
                width: 72,
                child: Center(
                  child: Text(
                    '${st.countdownMinutes}분',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              Container(width: 1, height: 36, color: c.line),
              _StepperCell(
                label: '+',
                enabled: true,
                onTap: () => notifier.adjustCountdownMinutes(1),
              ),
              Container(width: 1, height: 36, color: c.line),
              _StepperCell(
                label: '+10',
                enabled: true,
                onTap: () => notifier.adjustCountdownMinutes(10),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildChildTimerRow(
    AppColors c,
    AppState st,
    ActiveTimerRun run,
    ChildTimerRun kid,
    int idx,
    AppStateNotifier notifier,
  ) {
    final lane = st.laneById(kid.laneId);
    final effectiveNow = run.paused ? (run.pausedAtMs ?? st.nowEpochMs) : st.nowEpochMs;
    final sec = kid.ended
        ? kid.frozenSeconds
        : ((effectiveNow - kid.startMs - (run.pauseAccMs - kid.pauseAccAtStartMs)) /
                  1000.0)
              .clamp(0.0, 864000.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: AppColors.parseHex(lane?.colorHex ?? '#3150D0'),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              lane?.parts.skip(1).join(' › ') ?? kid.laneId,
              style: TextStyle(fontSize: 13, color: c.ink),
            ),
          ),
          Text(
            StudyDateUtils.formatClockSeconds(sec),
            style: TextStyle(
              fontSize: 16,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 8),
          if (kid.ended)
            Text('멈춤', style: TextStyle(fontSize: 12, color: c.mute))
          else
            TextButton(
              onPressed: () => notifier.stopChildTimerAt(idx),
              child: const Text('멈추기'),
            ),
        ],
      ),
    );
  }

  Widget _buildTabletTodayPanel(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    if (st.trackerPanelCollapsed) {
      return Container(
        width: 56,
        decoration: BoxDecoration(
          color: c.bg,
          border: Border(left: BorderSide(color: c.line)),
        ),
        padding: const EdgeInsets.only(top: 10),
        alignment: Alignment.topCenter,
        child: IconButton(
          tooltip: '오늘 측정 펼치기',
          icon: Icon(LucideIcons.panelRight, size: 20, color: c.mute),
          onPressed: notifier.toggleTrackerPanelCollapsed,
        ),
      );
    }

    final todayLogs = st.trackerLogs
        .where(
          (r) =>
              StudyDateUtils.dayIndexFromEpochMs(
                r.startMs,
                dayStart: st.dayStartTime,
              ) ==
              st.todayIndex,
        )
        .toList()
      ..sort((a, b) => b.startMs.compareTo(a.startMs));

    return Container(
      // 본문 폭의 36%, 240~300
      width: (context.bodyWidth * 0.36).clamp(240.0, 300.0),
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(left: BorderSide(color: c.line)),
      ),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: '오늘 측정 접기',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(LucideIcons.panelRight, size: 19, color: c.mute),
                    onPressed: notifier.toggleTrackerPanelCollapsed,
                  ),
                  Text(
                    '오늘 측정',
                    style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => notifier.setTrackerSubTab(.log),
                child: const Text('기록 보기'),
              ),
            ],
          ),
          if (todayLogs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '아직 없어요.',
                style: TextStyle(fontSize: 13, color: c.mute),
              ),
            )
          else
            for (final r in todayLogs)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: Text(
                        '${StudyDateUtils.formatHmFromEpochMs(r.startMs)}~${r.endMs != null ? StudyDateUtils.formatHmFromEpochMs(r.endMs!) : '?'}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.mute,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        r.laneId != null
                            ? (st.laneById(r.laneId)?.shortLabel ?? '')
                            : '영역 없음',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: r.laneId != null ? c.ink : c.amber,
                        ),
                      ),
                    ),
                    Text(
                      r.endMs != null
                          ? StudyDateUtils.formatDurationSeconds(
                              r.durationSeconds,
                            )
                          : '',
                      style: TextStyle(fontSize: 12.5, color: c.mute),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 18),
          Text(
            '시험 타이머',
            style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => notifier.setTrackerSubTab(.exam),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '수능 (전 과목)',
                    style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '템플릿 ${st.examTemplates.length}개 · 시험 타이머로 전환',
                    style: TextStyle(fontSize: 12, color: c.mute),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperCell extends StatelessWidget {
  const _StepperCell({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: enabled ? c.ink : c.line,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  const _CircleActionBtn({
    required this.size,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.enabled,
    required this.icon,
    this.iconSize = 24,
    required this.tooltip,
    required this.onTap,
  });

  final double size;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool enabled;
  final IconData icon;
  final double iconSize;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.35,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        elevation: size >= 70 ? 3 : 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: Tooltip(
            message: tooltip,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Icon(icon, size: iconSize, color: foregroundColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExamTimerView extends ConsumerWidget {
  const _ExamTimerView({required this.onCreateTemplate});

  final VoidCallback onCreateTemplate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final ex = st.activeExamRun;

    if (ex == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '시험 템플릿',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              TextButton.icon(
                onPressed: onCreateTemplate,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('만들기'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final tpl in st.examTemplates)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surf,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tpl.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${tpl.kind} · ${tpl.area}${tpl.kind == '복합' ? ' · ${tpl.testOnlyItems.length}과목' : ''} · ${tpl.totalTestMinutes}분',
                          style: TextStyle(fontSize: 12, color: c.mute),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (tpl.kind == '복합') ...[
                          const SizedBox(height: 6),
                          Text(
                            [
                              for (final s in tpl.testOnlyItems)
                                '${s.subjectName} ${s.minutes}분',
                            ].join('  '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.mute),
                          ),
                        ],
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => notifier.startExam(tpl),
                    child: const Text('시작'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          AllowWrap(child: Text(
            '카운트다운만 써요. 일찍 멈추면 지난 시간을 기록하고, 0에 닿으면 그 과목이 끝나요. 시험 시간은 공부 시간으로 세지 않아요.',
            style: TextStyle(fontSize: 12.5, color: c.mute),
          )),
        ],
      );
    }

    final tpl = st.examTemplates.firstWhere((t) => t.id == ex.templateId);
    final step = tpl.items[ex.stepIndex];
    final tests = tpl.testOnlyItems;
    final currentTestOrder =
        tpl.items.sublist(0, ex.stepIndex + 1).where((i) => i.isTest).length - 1;
    final totalSec =
        (step.isTest ? step.minutes : (step.breakMinutes ?? 10)) * 60.0;
    final elapsed = ((st.nowEpochMs - ex.stepStartMs) / 1000.0).clamp(
      0.0,
      totalSec,
    );
    final leftSec = (totalSec - elapsed).clamp(0.0, totalSec);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: '전체 화면',
                  onPressed: () => notifier.setTimerFullscreen(true),
                  icon: const Icon(LucideIcons.maximize2, size: 20),
                ),
              ),
              ChipRow(
                spacing: 6,
                center: true,
                children: [
                  for (final (idx, tItem) in tests.indexed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: idx < currentTestOrder ||
                                (idx == currentTestOrder && !step.isTest)
                            ? c.priC
                            : idx == currentTestOrder
                            ? c.pri
                            : c.surf2,
                      ),
                      child: Text(
                        tItem.subjectName!,
                        style: TextStyle(
                          fontSize: 12,
                          color: idx < currentTestOrder ||
                                  (idx == currentTestOrder && !step.isTest)
                              ? c.priText
                              : idx == currentTestOrder
                              ? c.onPri
                              : c.mute,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${tpl.name}${step.isTest ? ' · ${currentTestOrder + 1}/${tests.length}교시' : ''}',
                style: TextStyle(fontSize: 12.5, color: c.mute),
              ),
              const SizedBox(height: 2),
              Text(
                step.isTest
                    ? step.subjectName!
                    : (step.breakLabel ?? '쉬는 시간'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 20),
              DigitalClockDisplay(
                text: StudyDateUtils.formatCountdownClock(leftSec),
                skin: st.numberSkin,
                large: true,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    value: totalSec > 0 ? (elapsed / totalSec).clamp(0.0, 1.0) : 0,
                    backgroundColor: c.surf2,
                    color: step.isTest ? c.pri : const Color(0xFF26A69A),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (step.isTest)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CircleActionBtn(
                      size: 56,
                      backgroundColor: c.surf2,
                      foregroundColor: c.ink,
                      enabled: true,
                      icon: LucideIcons.flag,
                      tooltip: '랩 찍기',
                      onTap: () {
                        notifier.recordExamLap();
                        context.showAppSnackBar(
                          '랩 ${ex.laps.length + 1} · ${StudyDateUtils.formatClockSeconds(elapsed)}',
                        );
                      },
                    ),
                    const SizedBox(width: 22),
                    _CircleActionBtn(
                      size: 80,
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      enabled: true,
                      icon: LucideIcons.square,
                      iconSize: 30,
                      tooltip: '이 과목 끝내기',
                      onTap: () =>
                          notifier.advanceExamStep(skipCurrentTest: false),
                    ),
                    const SizedBox(width: 22),
                    _CircleActionBtn(
                      size: 56,
                      backgroundColor: c.surf2,
                      foregroundColor: c.ink,
                      enabled: true,
                      icon: LucideIcons.skipForward,
                      tooltip: '과목 건너뛰기',
                      onTap: () =>
                          notifier.advanceExamStep(skipCurrentTest: true),
                    ),
                  ],
                )
              else
                FilledButton(
                  onPressed: () =>
                      notifier.advanceExamStep(skipCurrentTest: false),
                  child: const Text('다음 시험 바로 시작'),
                ),
              if (ex.laps.isNotEmpty) ...[
                const SizedBox(height: 18),
                for (final (idx, lap) in ex.laps.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: ValueKey('lap_$idx'),
                            initialValue: lap.name,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            onChanged: (v) => notifier.renameExamLap(idx, v),
                          ),
                        ),
                        Text(
                          '${lap.subject} · ${StudyDateUtils.formatClockSeconds(lap.elapsedSeconds)}',
                          style: TextStyle(fontSize: 12.5, color: c.mute),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 14),
              TextButton(
                onPressed: notifier.stopEntireExam,
                child: const Text('시험 전체 멈추기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateExamTemplateScreen extends ConsumerStatefulWidget {
  const _CreateExamTemplateScreen({required this.onExit});

  final VoidCallback onExit;

  @override
  ConsumerState<_CreateExamTemplateScreen> createState() =>
      _CreateExamTemplateScreenState();
}

class _CreateExamTemplateScreenState
    extends ConsumerState<_CreateExamTemplateScreen> {
  final _nameCtrl = TextEditingController();
  final _minsCtrl = TextEditingController(text: '80');
  String? _selectedLaneId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _minsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appStateProvider);
    final laneId = _selectedLaneId ?? st.lanes.first.id;
    final lane = st.laneById(laneId) ?? st.lanes.first;

    return CustomInputScaffold(
      title: '시험 템플릿 만들기',
      leadText: '과목 노드에 제한 시간을 붙여 단일 시험 템플릿을 만들어요.',
      onExit: widget.onExit,
      onSave: () {
        final name = _nameCtrl.text.trim().isEmpty
            ? lane.shortLabel
            : _nameCtrl.text.trim();
        final mins = int.tryParse(_minsCtrl.text.trim()) ?? 60;
        ref.read(appStateProvider.notifier).addExamTemplate(
          name: name,
          area: lane.area,
          laneId: lane.id,
          minutes: mins,
        );
        context.showAppSnackBar('시험 템플릿을 추가했어요.');
        widget.onExit();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: laneId,
            decoration: const InputDecoration(
              labelText: '과목 노드 (1층)',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final l in st.lanes)
                DropdownMenuItem(value: l.id, child: Text(l.path)),
            ],
            onChanged: (v) => setState(() => _selectedLaneId = v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: '템플릿 이름',
              hintText: '예: 국어 실전 모의',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _minsCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '제한 시간 (분)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackerLogView extends ConsumerStatefulWidget {
  const _TrackerLogView();

  @override
  ConsumerState<_TrackerLogView> createState() => _TrackerLogViewState();
}

class _TrackerLogViewState extends ConsumerState<_TrackerLogView> {
  String _view = 'time'; // 'time' | 'node'
  String _sort = 'new'; // 'new' | 'old' | 'len'

  Future<void> _openEditSheet(TrackerLogEntry log) async {
    final startStr = StudyDateUtils.formatHmFromEpochMs(log.startMs);
    final endStr = log.endMs != null
        ? StudyDateUtils.formatHmFromEpochMs(log.endMs!)
        : StudyDateUtils.formatHmFromEpochMs(log.startMs + 30 * 60000);
    final sCtrl = TextEditingController(text: startStr);
    final eCtrl = TextEditingController(text: endStr);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final c = ctx.colors;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              14,
              22,
              22 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '기록 고치기',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
                AllowWrap(child: Text(
                  '${StudyDateUtils.formatYmdWeekFromEpochMs(log.startMs)}${log.registered ? ' · 플래너와 공유된 기록이라 고치면 양쪽에 반영돼요' : ''}',
                  style: TextStyle(fontSize: 13, color: c.mute),
                )),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: sCtrl,
                        decoration: const InputDecoration(
                          labelText: '시작 (HH:MM)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: eCtrl,
                        decoration: const InputDecoration(
                          labelText: '끝 (HH:MM)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('취소'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final baseKst = DateTime.fromMillisecondsSinceEpoch(
                          log.startMs + const Duration(hours: 9).inMilliseconds,
                          isUtc: true,
                        );
                        final sMin = StudyDateUtils.parseMinutesOfDay(
                          sCtrl.text,
                        );
                        final eMin = StudyDateUtils.parseMinutesOfDay(
                          eCtrl.text,
                        );
                        if (eMin <= sMin) {
                          ctx.showAppSnackBar('끝 시각이 시작 시각보다 뒤여야 해요.');
                          return;
                        }
                        final newStart = DateTime.utc(
                          baseKst.year,
                          baseKst.month,
                          baseKst.day,
                          sMin ~/ 60,
                          sMin % 60,
                        ).subtract(const Duration(hours: 9)).millisecondsSinceEpoch;
                        final newEnd = DateTime.utc(
                          baseKst.year,
                          baseKst.month,
                          baseKst.day,
                          eMin ~/ 60,
                          eMin % 60,
                        ).subtract(const Duration(hours: 9)).millisecondsSinceEpoch;

                        ref.read(appStateProvider.notifier).editTrackerLog(
                          logId: log.id,
                          startMs: newStart,
                          endMs: newEnd,
                        );
                        Navigator.of(ctx).pop();
                        context.showAppSnackBar('기록을 고쳤어요.');
                      },
                      child: const Text('저장'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    final sorted = [...st.trackerLogs]..sort((a, b) {
      if (_sort == 'old') return a.startMs.compareTo(b.startMs);
      if (_sort == 'len') {
        return b.durationSeconds.compareTo(a.durationSeconds);
      }
      return b.startMs.compareTo(a.startMs);
    });

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          // 보기 전환 + 정렬 메뉴는 한 줄. 정렬 메뉴는 남는 폭 안에서 오른쪽 끝.
          child: Row(
            children: [
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 'time', label: Text('시간순')),
                  ButtonSegment(value: 'node', label: Text('노드별 합계')),
                ],
                selected: {_view},
                onSelectionChanged: (s) => setState(() => _view = s.first),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: DropdownButton<String>(
                    value: _sort,
                    underline: const SizedBox.shrink(),
                    isExpanded: true,
                    alignment: AlignmentDirectional.centerEnd,
                    items: _view == 'time'
                        ? const [
                            DropdownMenuItem(
                              value: 'new',
                              child: Text(
                                '최근 순',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'old',
                              child: Text(
                                '오래된 순',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'len',
                              child: Text(
                                '긴 순',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ]
                        : const [
                            DropdownMenuItem(
                              value: 'new',
                              child: Text(
                                '많은 순',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'old',
                              child: Text(
                                '적은 순',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                    onChanged: (v) {
                      if (v != null) setState(() => _sort = v);
                    },
                  ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _view == 'time'
              ? _buildTimeLogList(c, st, sorted, notifier)
              : _buildNodeSummaryList(c, st),
        ),
      ],
    );
  }

  Widget _buildTimeLogList(
    AppColors c,
    AppState st,
    List<TrackerLogEntry> sorted,
    AppStateNotifier notifier,
  ) {
    final grouped = <String, List<TrackerLogEntry>>{};
    for (final r in sorted) {
      final k = StudyDateUtils.formatYmdWeekFromEpochMs(r.startMs);
      grouped.putIfAbsent(k, () => []).add(r);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  '${StudyDateUtils.formatDurationSeconds(entry.value.where((r) => r.endMs != null && !r.isExam).fold<double>(0, (a, r) => a + r.durationSeconds))} 공부',
                  style: TextStyle(fontSize: 12, color: c.mute),
                ),
              ],
            ),
          ),
          for (final r in entry.value)
            InkWell(
              onTap: () => _openEditSheet(r),
              child: Container(
                constraints: const BoxConstraints(minHeight: 58),
                padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 42,
                      decoration: BoxDecoration(
                        color: r.laneId != null
                            ? AppColors.parseHex(
                                st.laneById(r.laneId)?.colorHex ?? '#3150D0',
                              )
                            : Colors.transparent,
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 48,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            StudyDateUtils.formatHmFromEpochMs(r.startMs),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            r.endMs != null
                                ? StudyDateUtils.formatHmFromEpochMs(r.endMs!)
                                : '??:??',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mute,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.laneId != null
                                ? (st.laneById(r.laneId)?.path ?? '')
                                : (r.area ?? '영역 없음'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: r.laneId != null || r.area != null
                                  ? c.ink
                                  : c.amber,
                            ),
                          ),
                          Text(
                            r.crashed
                                ? '앱이 꺼져서 끝 시간이 비어 있어요 · 눌러서 고치기'
                                : '${r.title.isNotEmpty ? r.title : (r.laneId != null ? '한 일' : '등록하면 플래너의 "한 일"이 돼요')}${r.isExam ? ' · 시험 (공부 시간 아님)' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: r.crashed ? c.need : c.mute,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (r.endMs != null)
                      Text(
                        StudyDateUtils.formatDurationSeconds(r.durationSeconds),
                        style: TextStyle(fontSize: 12.5, color: c.mute),
                      ),
                    const SizedBox(width: 6),
                    if (r.registered)
                      IconButton(
                        tooltip: '플래너 기록으로 가기',
                        icon: Icon(
                          LucideIcons.calendar,
                          size: 18,
                          color: c.priText,
                        ),
                        onPressed: () {
                          final d = StudyDateUtils.dayIndexFromEpochMs(
                            r.startMs,
                            dayStart: st.dayStartTime,
                          );
                          notifier.navigateTo(
                            mainTab: .planner,
                            plannerSub: .calendar,
                            plannerMode: .view,
                            jumpDay: d,
                          );
                          context.showAppSnackBar(
                            '플래너 캘린더의 ${StudyDateUtils.formatMonthDayWeek(d)}로 왔어요.',
                          );
                        },
                      )
                    else
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.amber,
                          side: BorderSide(color: c.amber),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () async {
                          final picked = await showNodePickerSheet(
                            context,
                            title: '영역이나 계획 붙이기',
                          );
                          if (!mounted || picked == null) return;
                          notifier.registerUnassignedTrackerLog(
                            logId: r.id,
                            target: picked,
                          );
                          context.showAppSnackBar(
                            '플래너에 등록했어요. 이제 양쪽 로그에서 보고 고칠 수 있어요.',
                          );
                        },
                        child: const Text('등록'),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildNodeSummaryList(AppColors c, AppState st) {
    final map = <String, ({Color color, double studySec, double examSec})>{};
    for (final r in st.trackerLogs.where((x) => x.endMs != null)) {
      final lane = st.laneById(r.laneId);
      final key = lane?.path ?? (r.area ?? '영역 없음');
      final col = lane != null
          ? AppColors.parseHex(lane.colorHex)
          : c.faint;
      final prev = map[key] ?? (color: col, studySec: 0.0, examSec: 0.0);
      map[key] = (
        color: col,
        studySec: prev.studySec + (r.isExam ? 0.0 : r.durationSeconds),
        examSec: prev.examSec + (r.isExam ? r.durationSeconds : 0.0),
      );
    }

    final entries = map.entries.toList()
      ..sort(
        (a, b) => _sort == 'old'
            ? a.value.studySec.compareTo(b.value.studySec)
            : b.value.studySec.compareTo(a.value.studySec),
      );
    final maxSec = entries.fold<double>(
      60.0,
      (m, e) => (e.value.studySec + e.value.examSec) > m
          ? (e.value.studySec + e.value.examSec)
          : m,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
      children: [
        for (final e in entries)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: e.value.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        e.key,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                    ),
                    Text(
                      StudyDateUtils.formatDurationSeconds(e.value.studySec),
                      style: TextStyle(fontSize: 13, color: c.ink),
                    ),
                    if (e.value.examSec > 0)
                      Text(
                        ' + 시험 ${StudyDateUtils.formatDurationSeconds(e.value.examSec)}',
                        style: TextStyle(fontSize: 12, color: c.mute),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    height: 8,
                    color: c.surf2,
                    child: Row(
                      children: [
                        if (e.value.studySec > 0)
                          FractionallySizedBox(
                            widthFactor:
                                (e.value.studySec / maxSec).clamp(0.0, 1.0),
                            child: Container(color: e.value.color),
                          ),
                        if (e.value.examSec > 0)
                          FractionallySizedBox(
                            widthFactor:
                                (e.value.examSec / maxSec).clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: e.value.color.withValues(alpha: 0.3),
                                border: Border.all(color: e.value.color),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 측정 멈춤 시 항상 거치는 등록 결과 시트
class _StopResultSheetOverlay extends ConsumerStatefulWidget {
  const _StopResultSheetOverlay({required this.result});

  final StopResultPayload result;

  @override
  ConsumerState<_StopResultSheetOverlay> createState() =>
      _StopResultSheetOverlayState();
}

class _StopResultSheetOverlayState
    extends ConsumerState<_StopResultSheetOverlay> {
  TrackerTarget? _target;
  bool _checkPeriodPlan = false;
  bool _checkTodayPlan = false;

  @override
  void initState() {
    super.initState();
    _target = widget.result.target;
    _checkPeriodPlan = _target?.barId != null;
    _checkTodayPlan = _target?.todayTitle != null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final res = widget.result;

    final laneId = _target?.laneId;
    final periodBar = laneId == null
        ? null
        : st.bars
              .where(
                (b) =>
                    b.laneId == laneId &&
                    b.startDay <= st.todayIndex &&
                    b.endDay >= st.todayIndex,
              )
              .firstOrNull;
    final todaySuggested = laneId == null
        ? null
        : SeedData.todaySuggestedTasks[laneId];
    final hasAnyTarget = _target != null && _target!.hasAny;

    return Container(
      color: Colors.black.withValues(alpha: 0.42),
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                res.isExam ? '시험 결과' : '측정 결과',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                StudyDateUtils.formatDurationSeconds(res.totalSeconds),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                  color: c.ink,
                ),
              ),
              Text(
                '${StudyDateUtils.formatHmFromEpochMs(res.startMs)} ~ ${StudyDateUtils.formatHmFromEpochMs(res.endMs)}${res.pauses > 0 ? ' · 일시정지 ${res.pauses}번' : ''}',
                style: TextStyle(fontSize: 13, color: c.mute),
              ),
              if (res.isExam && res.examOutcomes != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final row in res.examOutcomes!)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                row.subjectName,
                                style: TextStyle(
                                  color: row.skipped ? c.mute : c.ink,
                                  decoration: row.skipped
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(
                                row.skipped
                                    ? '건너뜀'
                                    : (row.usedSeconds != null
                                          ? '${StudyDateUtils.formatClockSeconds(row.usedSeconds!)} / ${row.plannedMinutes}:00'
                                          : '—'),
                                style: TextStyle(fontSize: 13, color: c.mute),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        '시험 시간은 같은 노드에 기록되지만 공부 시간으로 세지 않아요.',
                        style: TextStyle(fontSize: 12, color: c.mute),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                '대상',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.mute,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final picked = await showNodePickerSheet(
                    context,
                    title: '대상 바꾸기',
                  );
                  if (picked != null) {
                    setState(() {
                      _target = picked;
                      _checkPeriodPlan = picked.barId != null;
                      _checkTodayPlan = picked.todayTitle != null;
                    });
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasAnyTarget
                            ? st.formatTargetPath(_target)
                            : '영역 없음',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        hasAnyTarget
                            ? '눌러서 바꾸기'
                            : '영역이나 계획을 고르면 플래너에 "한 일"로 등록돼요',
                        style: TextStyle(fontSize: 12, color: c.mute),
                      ),
                    ],
                  ),
                ),
              ),
              if (laneId != null && !res.isExam) ...[
                const SizedBox(height: 12),
                Text(
                  '무엇을 했나요',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.mute,
                  ),
                ),
                if (periodBar != null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _checkPeriodPlan,
                    onChanged: (v) =>
                        setState(() => _checkPeriodPlan = v ?? false),
                    title: const Text(
                      '이번 시기에 하기로 한 이것을 했다',
                      style: TextStyle(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      periodBar.title,
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ),
                if (todaySuggested != null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _checkTodayPlan,
                    onChanged: (v) =>
                        setState(() => _checkTodayPlan = v ?? false),
                    title: const Text(
                      '오늘 하기로 한 이것을 했다',
                      style: TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      todaySuggested,
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              // 버튼은 한 줄. 좁으면 버튼 글자가 말줄임.
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: TextButton(
                    onPressed: () {
                      notifier.finalizeStopResult(
                        registerToPlanner: false,
                        chosenTarget: _target,
                      );
                      context.showAppSnackBar(
                        '트래커 기록에만 남겼어요. 나중에 영역을 붙여 등록할 수 있어요.',
                      );
                    },
                    child: const Text(
                      '등록 없이 넘기기',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FilledButton(
                    onPressed: !hasAnyTarget
                        ? null
                        : () {
                            notifier.finalizeStopResult(
                              registerToPlanner: true,
                              chosenTarget: _target,
                              linkedPlan: _checkPeriodPlan ? periodBar : null,
                              todayPlanTitle: _checkTodayPlan
                                  ? todaySuggested
                                  : null,
                            );
                            context.showAppSnackBar('플래너에 "한 일"로 등록했어요.');
                          },
                    child: const Text(
                      '플래너에 등록',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ver.1.0.1 전체 화면 타이머 오버레이 (수동 90° 회전 + 화면 켜짐 유지 표시 + 터치 시 3.5초간 컨트롤 표시)
class FullscreenTimerOverlay extends ConsumerStatefulWidget {
  const FullscreenTimerOverlay({super.key});

  @override
  ConsumerState<FullscreenTimerOverlay> createState() =>
      _FullscreenTimerOverlayState();
}

class _FullscreenTimerOverlayState
    extends ConsumerState<FullscreenTimerOverlay> {
  bool _controlsVisible = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 3500), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _poke() {
    setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final timerSvc = ref.watch(timerServiceProvider);
    final isExam = st.trackerSubTab == .exam && st.activeExamRun != null;

    Widget content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _poke,
      child: Container(
        color: const Color(0xFF0B0D12),
        child: SafeArea(
          child: Stack(
            children: [
              // 중앙 타이머 비주얼
              Center(
                child: isExam
                    ? _buildExamFullscreenCenter(st)
                    : _buildNormalFullscreenCenter(st, timerSvc),
              ),

              // 상단 바 (대상 경로 / 화면 켜짐 유지 / 회전 / 나가기)
              AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 250),
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            isExam
                                ? (st.examTemplates
                                      .firstWhere(
                                        (t) =>
                                            t.id ==
                                            st.activeExamRun!.templateId,
                                      )
                                      .name)
                                : st.formatTargetPath(st.trackerTarget),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF9AA1AD),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (st.keepScreenAwake)
                              const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Row(
                                  children: [
                                    Icon(
                                      LucideIcons.sun,
                                      size: 15,
                                      color: Color(0xFF9AA1AD),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      '화면 켜짐 유지',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF9AA1AD),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            IconButton(
                              tooltip: '화면 회전',
                              onPressed: notifier.toggleFullscreenRotation,
                              icon: const Icon(
                                LucideIcons.rotateCw,
                                color: Color(0xFFEEF0F5),
                              ),
                            ),
                            IconButton(
                              tooltip: '전체 화면 나가기',
                              onPressed: () =>
                                  notifier.setTimerFullscreen(false),
                              icon: const Icon(
                                LucideIcons.minimize2,
                                color: Color(0xFFEEF0F5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 하단 조작 버튼
              Positioned(
                left: 0,
                right: 0,
                bottom: 36,
                child: AnimatedOpacity(
                  opacity: _controlsVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 250),
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: Center(
                      child: isExam
                          ? FilledButton(
                              onPressed: () => notifier.advanceExamStep(
                                skipCurrentTest: false,
                              ),
                              child: const Text('이 단계 마치고 다음으로'),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _CircleActionBtn(
                                  size: 56,
                                  backgroundColor: const Color(0xFF1D212B),
                                  foregroundColor: Colors.white,
                                  enabled: st.activeRun != null,
                                  icon: LucideIcons.square,
                                  tooltip: '정지',
                                  onTap: notifier.stopActiveTimer,
                                ),
                                const SizedBox(width: 24),
                                _CircleActionBtn(
                                  size: 80,
                                  backgroundColor: AppColors.primaryColor,
                                  foregroundColor: Colors.white,
                                  enabled: true,
                                  icon: (st.activeRun == null ||
                                          st.activeRun!.paused)
                                      ? LucideIcons.play
                                      : LucideIcons.pause,
                                  iconSize: 32,
                                  tooltip: '시작/일시정지',
                                  onTap: notifier.startOrTogglePauseTimer,
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (st.isFullscreenRotated) {
      content = RotatedBox(quarterTurns: 1, child: content);
    }
    return Scaffold(backgroundColor: const Color(0xFF0B0D12), body: content);
  }

  Widget _buildNormalFullscreenCenter(AppState st, dynamic timerSvc) {
    final (fMin, bMin, _) = timerSvc.resolveFocusBreak(
      target: st.trackerTarget,
      lanes: st.lanes,
      areaTimers: st.areaTimers,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );
    final computed = timerSvc.computeView(
      method: st.timerMethod,
      pomoMode: st.pomoMode,
      countdownMinutes: st.countdownMinutes,
      run: st.activeRun,
      nowMs: st.nowEpochMs,
      effectiveFocusMin: fMin,
      effectiveBreakMin: bMin,
    );
    // 전체 화면 덮개는 창 전체가 본문이다. 창의 짧은 변에 맞추고 300~440 사이(좁으면 더 작게).
    final scr = context.screenSize;
    final base = context.windowSize.isCompact ? 300.0 : 440.0;
    final sz = math.min(base, math.min(scr.width - 48, scr.height - 260))
        .clamp(160.0, base);
    if (st.timerMethod == .pomo) {
      return PomodoroDiscWidget(
        fraction: computed.fraction,
        lap: computed.lap,
        isBreak: computed.isBreak,
        stars: computed.stars,
        size: sz,
        pair: st.pomoPair,
        auraEnabled: st.pomoAuraEnabled,
        darkSurfaceOverride: const Color(0xFF1D212B),
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: DigitalClockDisplay(
        text: computed.displayClock,
        skin: st.numberSkin,
        large: true,
        overrideTextColor: const Color(0xFFF3F4F7),
      ),
    );
  }

  Widget _buildExamFullscreenCenter(AppState st) {
    final ex = st.activeExamRun!;
    final tpl = st.examTemplates.firstWhere((t) => t.id == ex.templateId);
    final step = tpl.items[ex.stepIndex];
    final totalSec =
        (step.isTest ? step.minutes : (step.breakMinutes ?? 10)) * 60.0;
    final elapsed = ((st.nowEpochMs - ex.stepStartMs) / 1000.0).clamp(
      0.0,
      totalSec,
    );
    final leftSec = (totalSec - elapsed).clamp(0.0, totalSec);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          step.isTest ? step.subjectName! : (step.breakLabel ?? '쉬는 시간'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: Color(0xFFEEF0F5),
          ),
        ),
        const SizedBox(height: 16),
        DigitalClockDisplay(
          text: StudyDateUtils.formatCountdownClock(leftSec),
          skin: st.numberSkin,
          large: true,
          overrideTextColor: const Color(0xFFF3F4F7),
        ),
      ],
    );
  }
}

/// 위젯 테스트용: 시험 템플릿 만들기 화면을 바로 띄운다.
@visibleForTesting
Widget debugCreateExamTemplateScreen() =>
    _CreateExamTemplateScreen(onExit: () {});
