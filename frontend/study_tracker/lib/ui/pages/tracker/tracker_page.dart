import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/korean_particle.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../feature/timer/provider/timer_provider.dart';
import '../../../models/app_stats.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../../models/tracker_levels.dart';
import '../../widget/common/preview_frame.dart';
import '../../widget/common/custom_input_scaffold.dart';
import '../../widget/common/node_color.dart';
import '../../widget/common/node_picker_sheet.dart';
import 'widgets/tracker_skeleton.dart';
import 'widgets/tracker_visuals.dart';
import '../../widget/common/pomodoro_pair_editor.dart';
import '../../widget/common/nav_tab_bar.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/clipped_column.dart';
import '../../widget/common/tracker_block_message.dart';
import '../../widget/common/action_sheet.dart';
import '../../widget/common/date_time_range_fields.dart';
import '../../widget/common/app_text_controller.dart';
import '../../widget/common/app_select.dart';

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
            .pomo || .stopwatch => const _NormalTimerView(),
            .exam => ExamTimerView(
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

  static Future<void> _showSkinPicker(
    BuildContext context,
    WidgetRef ref,
    NumberSkin current,
  ) {
    // 가로 폰(heightCompact): 시트는 화면 높이의 90%까지, 내용은 안에서 스크롤,
    // 견본은 가로 한 줄. 그 밖에는 기본 시트 높이(9/16)까지, 견본은 세로로.
    final compact = context.isHeightCompact;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * (compact ? 0.9 : 9 / 16),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final c = ctx.colors;
        void pick(NumberSkin skin) {
          ref.read(appStateProvider.notifier).setNumberSkin(skin);
          Navigator.of(ctx).pop();
        }

        BoxDecoration frame(NumberSkin skin) => BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: current == skin ? c.pri : c.line,
            width: current == skin ? 2 : 1,
          ),
        );
        // 가로 한 줄 견본: 숫자 칸 높이는 시트 높이에 맞춰 줄인다
        final swatchH = (MediaQuery.sizeOf(ctx).height * 0.9 - 150).clamp(
          28.0,
          64.0,
        );
        Widget rowSwatch(NumberSkin skin) => InkWell(
          key: ValueKey('skin_swatch_${skin.key}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => pick(skin),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            decoration: frame(skin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: swatchH,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DigitalClockDisplay(
                      text: '25:00',
                      skin: skin,
                      large: false,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  skin.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w500, color: c.ink),
                ),
              ],
            ),
          ),
        );
        Widget columnSwatch(NumberSkin skin) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            key: ValueKey('skin_swatch_${skin.key}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => pick(skin),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: frame(skin),
              child: Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: DigitalClockDisplay(
                        text: '25:00',
                        skin: skin,
                        large: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    skin.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w500, color: c.ink),
                  ),
                ],
              ),
            ),
          ),
        );
        return SafeArea(
          child: SingleChildScrollView(
            key: const ValueKey('skin_sheet_scroll'),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 4),
                AllowWrap(
                  child: Text(
                    '모양만 바뀌고 기록에는 영향이 없어요. 서식과 꾸미기는 설정에서 더 다뤄요.',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                ),
                const SizedBox(height: 14),
                if (compact)
                  Row(
                    children: [
                      for (final (i, skin) in NumberSkin.values.indexed) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(child: rowSwatch(skin)),
                      ],
                    ],
                  )
                else
                  for (final skin in NumberSkin.values) columnSwatch(skin),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 측정 취소 확인: 버리면 기록도 결과 창도 남지 않는다.
  static Future<void> _confirmDiscard(
    BuildContext context,
    VoidCallback discard,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('측정을 버릴까요?'),
        content: const AllowWrap(child: Text('지금 측정한 시간은 기록에 남지 않아요.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('계속 측정'),
          ),
          FilledButton(
            key: const ValueKey('discard_confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('버리기'),
          ),
        ],
      ),
    );
    if (ok == true) discard();
  }

  /// 시험 과목 넘기기 확인(issues_1208 J-3). 창이 떠 있어도 시험 시간은 흐른다.
  /// 넘기는 순간 과목이 이미 바뀌었으면(그사이 시간이 다 됨) 넘기지 않는다.
  static Future<void> _confirmSkipExam(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final st = ref.read(appStateProvider);
    final ex = st.activeExamRun;
    final tpl = st.activeExamTemplate;
    if (ex == null || tpl == null) return;
    final cur = tpl.items[ex.stepIndex].label;
    final nextIdx = ex.stepIndex + 1;
    final body = nextIdx < tpl.items.length
        ? () {
            final next = tpl.items[nextIdx].label;
            return "'$cur'${objectParticle(cur)} 여기서 끝내고 "
                "'$next'${directionParticle(next)} 넘길까요?";
          }()
        : "'$cur'${objectParticle(cur)} 여기서 끝내고 시험을 마칠까요?";
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('과목 넘기기'),
        content: AllowWrap(child: Text(body)),
        actions: [
          TextButton(
            key: const ValueKey('exam_skip_cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            key: const ValueKey('exam_skip_confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('넘기기'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final now = ref.read(appStateProvider).activeExamRun;
    if (now == null || now.stepIndex != ex.stepIndex) return;
    ref.read(appStateProvider.notifier).advanceExamStep(skipCurrentTest: true);
  }

  /// 보기 아이콘: 원판은 시계, 카운트다운은 LED 숫자
  static NavTabItem _viewItem(
    PomoView v,
    AppState st,
    AppStateNotifier notifier,
  ) => NavTabItem(
    icon: LucideIcons.clock,
    iconBuilder: v == .countdown
        ? (color) => LedDigitsIcon(color: color, size: 15)
        : null,
    label: v.label,
    selected: st.pomoView == v,
    onTap: () => notifier.setPomoView(v),
  );

  /// 포모도로 색 시트: 색 쌍마다 미리보기 원판과 이름. 누르면 바로 적용하고 닫힌다.
  static Future<void> _showPomoColorSheet(BuildContext context) {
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
                // 가로 폰은 90%까지(목록은 안에서 스크롤)
                maxHeight:
                    MediaQuery.sizeOf(ctx).height *
                    (ctx.isHeightCompact ? 0.9 : 0.8),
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
                    AllowWrap(
                      child: Text(
                        '모양만 바뀌고 기록에는 영향이 없어요. 측정 중에도 바꿀 수 있어요.',
                        style: TextStyle(fontSize: 13, color: c.mute),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (ctx.isHeightCompact)
                      // 가로 폰: 견본을 가로 한 줄로(넘치면 가로 스크롤),
                      // 크기는 시트 높이에 맞춰 줄인다
                      _pairRow(ctx, ref, st)
                    else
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
                                        width: st.pomoColorId == pair.id
                                            ? 2
                                            : 1,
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

  /// 가로 폰 포모도로 색 견본 한 줄
  static Widget _pairRow(BuildContext ctx, WidgetRef ref, AppState st) {
    final c = ctx.colors;
    final swatch = (MediaQuery.sizeOf(ctx).height * 0.9 - 170).clamp(
      28.0,
      64.0,
    );
    return SizedBox(
      height: swatch + 44,
      child: ListView(
        key: const ValueKey('pomo_pair_row'),
        scrollDirection: Axis.horizontal,
        children: [
          for (final (i, pair) in st.pomoPairs.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            InkWell(
              key: ValueKey('pomo_pair_${pair.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                ref
                    .read(appStateProvider.notifier)
                    .updateTimerSettings(pomoColorId: pair.id);
                Navigator.of(ctx).pop();
              },
              child: Container(
                width: math.max(swatch + 16, 84),
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: st.pomoColorId == pair.id ? c.pri : c.line,
                    width: st.pomoColorId == pair.id ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    PomodoroPairPreview(
                      main: pair.main,
                      sub: pair.sub,
                      size: swatch,
                    ),
                    const Spacer(),
                    Text(
                      pair.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 측정 중 대상 칸: 고르기 창을 지금 노드 자리에서 열고, 고르면
  /// "지금 → 앞으로"를 확인한 뒤 재는 노드만 바꾼다(구간을 끊고 새로 엶).
  Future<void> _moveActiveTarget(
    BuildContext context,
    AppState st,
    AppStateNotifier notifier,
  ) async {
    final from = st.trackerTarget?.nodeId;
    final picked = await showNodePickerSheet(
      context,
      title: '재는 대상 옮기기',
      verb: '여기로 넘어가기',
      allowPlanLink: false,
      start: from,
    );
    if (picked == null || !context.mounted) return;
    if (picked.nodeId == from) {
      context.showAppSnackBar('지금 재고 있는 대상이에요.');
      return;
    }
    final c = context.colors;
    Widget line(String label, String path) => Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: c.mute),
          ),
        ),
        Expanded(
          child: Text(
            path,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: c.ink),
          ),
        ),
      ],
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${st.nodeLabel(picked.nodeId)}로 넘어가기',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            line('지금', st.formatTargetPath(st.trackerTarget)),
            const SizedBox(height: 8),
            line('앞으로', st.formatTargetPath(picked)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('넘어가기'),
          ),
        ],
      ),
    );
    if (ok == true) notifier.moveActiveTarget(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final timerSvc = ref.watch(timerServiceProvider);
    final run = st.activeRun;
    // 측정 중에는 측정한 칸에만 머물 수 있어 칸 = 측정 종류
    final isStopwatch = st.trackerSubTab == .stopwatch;
    final showDial = !isStopwatch && st.pomoView == .dial;

    // 측정 중에는 시작할 때 정한 집중·휴식 시간(노드를 옮겨도 그대로)
    final (resolvedFocus, resolvedBreak, _) = timerSvc.resolveFocusBreak(
      nodeId: st.trackerTarget?.nodeId,
      tree: st.tree,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );
    final focusMin = run?.focusMin ?? resolvedFocus;
    final breakMin = run?.breakMin ?? resolvedBreak;

    final computed = timerSvc.computeView(
      kind: isStopwatch ? .stopwatch : .pomo,
      withBreak: st.pomoBreak,
      run: run,
      nowMs: st.nowEpochMs,
      effectiveFocusMin: focusMin,
      effectiveBreakMin: breakMin,
    );

    final target = st.trackerTarget;
    final targetColor = nodeDotColor(st, target?.nodeId) ?? c.line;

    final targetSubText = target == null
        ? '눌러서 대상 고르기 · 멈출 때 정해도 돼요'
        : (target.barId != null
              ? '계획: ${st.bars.where((b) => b.id == target.barId).firstOrNull?.title ?? ''}'
              : '계획 연결 없음');

    // 대상 칸 + 팔레트·전체 화면·설정
    final targetRow = _TargetRow(
      dotColor: targetColor,
      title: st.formatTargetPath(target),
      subtitle: targetSubText,
      onTap: () async {
        if (run != null) {
          await _moveActiveTarget(context, st, notifier);
          return;
        }
        final picked = await showNodePickerSheet(
          context,
          start: target?.nodeId,
        );
        if (picked != null) notifier.setTrackerTarget(picked);
      },
      // 원판: 색 쌍 시트, 카운트다운·스톱워치: 숫자 표시 시트.
      // 측정 중에도 바꿀 수 있다(모양만 바뀜).
      paletteTooltip: showDial ? '포모도로 색 바꾸기' : '숫자 표시 바꾸기',
      onPalette: () => showDial
          ? _showPomoColorSheet(context)
          : _showSkinPicker(context, ref, st.numberSkin),
    );

    // 시계: 골격의 시계 칸 정중앙. 원판은 눈금 바깥 끝이 칸에 딱 맞고
    // (아우라는 크기 계산에 넣지 않음), 숫자는 칸에 맞춰 커지고 줄어든다.
    Widget clockFor(PomoView view) => LayoutBuilder(
      builder: (context, cons) {
        final side = math.min(cons.maxWidth, cons.maxHeight);
        return Center(
          child: view == .dial
              ? PomodoroDiscWidget(
                  fraction: computed.fraction,
                  lap: computed.lap,
                  isBreak: computed.isBreak,
                  stars: computed.stars,
                  size: side,
                  pair: st.pomoPair,
                  auraEnabled: st.pomoAuraEnabled,
                  fitTicks: true,
                )
              : _DigitsFit(
                  child: DigitalClockDisplay(
                    text: computed.displayClock,
                    skin: st.numberSkin,
                    large: true,
                  ),
                ),
        );
      },
    );
    // 포모도로 칸은 원판 | 카운트다운 두 쪽을 손가락을 따라 넘긴다(측정 중에도).
    final clock = isStopwatch
        ? _DigitsFit(
            child: DigitalClockDisplay(
              text: computed.displayClock,
              skin: st.numberSkin,
              large: true,
            ),
          )
        : _ClockPager<PomoView>(
            values: PomoView.values,
            view: st.pomoView,
            onViewChanged: notifier.setPomoView,
            pageBuilder: clockFor,
          );

    // 조작 버튼: 취소 / 시작·일시정지 / 정지. 취소·정지는 측정 중에만.
    final controls = _ControlsRow(
      running: run != null,
      primaryIcon: (run == null || run.paused)
          ? LucideIcons.play
          : LucideIcons.pause,
      primaryTooltip: (run == null || run.paused) ? '시작' : '일시정지',
      onPrimary: () {
        final block = notifier.startOrTogglePauseTimer();
        if (block != null) context.showTrackerBlocked(block);
      },
      onCancel: () => _confirmDiscard(context, notifier.discardActiveTimer),
      onStop: notifier.stopActiveTimer,
    );

    final bottomPad = TrackerSkeleton.bottomPadding(context);

    // 아래 영역
    // - 포모도로: 보기 캡슐(원판 | 카운트다운, 아이콘만). 눌러서 고르거나
    //   캡슐·시계를 좌우로 밀어 옮긴다.
    // - 스톱워치: 실행 버튼 바로 아래 구간 기록 버튼, 그 아래 끊은 구간.
    //   새 구간이 맨 아래에 붙고 목록은 남는 높이 안에서만 스크롤한다.
    final Widget below;
    if (isStopwatch) {
      below = _StopwatchLaps(
        run: run,
        bottomPadding: bottomPad,
        onLap: (run == null || run.paused) ? null : notifier.recordStopwatchLap,
        onRename: notifier.renameStopwatchLap,
      );
    } else {
      below = SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomPad),
        child: Center(
          child: _CapsuleSwipe(
            view: st.pomoView,
            onViewChanged: notifier.setPomoView,
            child: NavCapsuleBar(
              iconOnly: true,
              items: [
                for (final v in PomoView.values) _viewItem(v, st, notifier),
              ],
            ),
          ),
        ),
      );
    }

    return TrackerSkeleton(
      clock: clock,
      target: targetRow,
      // 옵션 줄(포모도로: 휴식 켬·끔, 스톱워치: 비움 — 구간 기록은 실행 버튼 아래)
      options: isStopwatch
          ? const SizedBox.shrink()
          : Center(
              child: _BreakToggle(st: st, notifier: notifier),
            ),
      controls: controls,
      below: below,
    );
  }
}

/// 포모도로 옵션 줄: 휴식 켬·끔(캡슐 높이 34). 켜면 집중 뒤 휴식, 끄면 쉬지
/// 않고 바퀴마다 별. 측정 중에는 바꾸지 않는다.
class _BreakToggle extends StatelessWidget {
  const _BreakToggle({required this.st, required this.notifier});

  final AppState st;
  final AppStateNotifier notifier;

  static const toggleKey = ValueKey('pomo_break_toggle');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = st.pomoBreak;
    void flip() {
      if (st.activeRun != null) {
        context.showAppSnackBar('측정 중에는 휴식을 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.');
      } else {
        notifier.setPomoBreak(!on);
      }
    }

    return Semantics(
      toggled: on,
      button: true,
      child: InkWell(
        key: toggleKey,
        borderRadius: BorderRadius.circular(999),
        onTap: flip,
        child: Container(
          height: 34,
          padding: const EdgeInsets.only(left: 14, right: 6),
          decoration: BoxDecoration(
            color: c.surf,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.coffee, size: 16, color: on ? c.pri : c.mute),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '휴식',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: c.ink,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              SizedBox(
                height: 30,
                child: FittedBox(
                  child: Switch(value: on, onChanged: (_) => flip()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 스톱워치 아래 영역: 실행 버튼 바로 아래 구간 기록 버튼(고정), 그 아래 끊은
/// 구간 목록. 새 구간은 맨 아래에 붙고, 목록은 남는 높이 안에서만 스크롤하며
/// 새 구간이 생기면 맨 아래로 내려간다.
class _StopwatchLaps extends StatefulWidget {
  const _StopwatchLaps({
    required this.run,
    required this.bottomPadding,
    required this.onLap,
    required this.onRename,
  });

  final ActiveTimerRun? run;
  final double bottomPadding;

  /// null이면 누를 수 없음(측정 전·일시정지)
  final VoidCallback? onLap;
  final void Function(int index, String name) onRename;

  static const buttonHeight = 40.0;

  @override
  State<_StopwatchLaps> createState() => _StopwatchLapsState();
}

class _StopwatchLapsState extends State<_StopwatchLaps> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(_StopwatchLaps old) {
    super.didUpdateWidget(old);
    final before = old.run?.laps.length ?? 0;
    final now = widget.run?.laps.length ?? 0;
    if (now <= before) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    final laps = run?.laps ?? const <LapRecord>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _StopwatchLaps.buttonHeight,
          child: Center(
            child: OutlinedButton.icon(
              key: const ValueKey('sw_lap_button'),
              onPressed: widget.onLap,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(LucideIcons.flag, size: 16),
              label: const Text(
                '구간 기록',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            key: const ValueKey('sw_lap_list'),
            controller: _scroll,
            padding: EdgeInsets.only(bottom: widget.bottomPadding),
            itemCount: laps.length,
            itemBuilder: (context, idx) {
              final lap = laps[idx];
              return _StopwatchLapRow(
                key: ValueKey('sw_lap_${run!.startMs}_$idx'),
                index: idx,
                lap: lap,
                splitSeconds:
                    lap.elapsedSeconds -
                    (idx == 0 ? 0.0 : laps[idx - 1].elapsedSeconds),
                onRename: (v) => widget.onRename(idx, v),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 시계 보기 쪽([values]: 포모도로 원판 | 카운트다운, 시험 막대 | 원)을 넘기는
/// PageView.
/// - 터치·마우스 드래그, 네이티브 트랙패드(PanZoom)는 PageView 드래그로 손가락을
///   따라 움직이고 쪽에 맞춰 멈춘다.
/// - 웹 트랙패드는 휠 신호(PointerScrollEvent)로 들어와 PageView가 쪽에 맞춰
///   멈추지 않으므로, 가로 성분이 큰 신호를 가져와 한 번에 한 쪽씩 넘긴다.
/// - 보기 캡슐로 고르면 그 쪽으로 넘어가고, 넘기면 캡슐 선택이 따라 바뀐다.
class _ClockPager<T> extends StatefulWidget {
  const _ClockPager({
    required this.values,
    required this.view,
    required this.onViewChanged,
    required this.pageBuilder,
  });

  final List<T> values;
  final T view;
  final ValueChanged<T> onViewChanged;
  final Widget Function(T view) pageBuilder;

  @override
  State<_ClockPager<T>> createState() => _ClockPagerState<T>();
}

/// 휠 신호가 이만큼(가로) 쌓이면 한 쪽 넘김
const _wheelThreshold = 40.0;

/// 신호가 이만큼 끊기면 다음 넘김을 받음(그 전 신호는 관성으로 보고 버림)
const _wheelQuiet = Duration(milliseconds: 250);

class _ClockPagerState<T> extends State<_ClockPager<T>> {
  late final _ctrl = PageController(initialPage: _index(widget.view));

  int _index(T v) => widget.values.indexOf(v);
  double _wheelAcc = 0;
  bool _wheelLocked = false;
  Duration? _wheelLast;

  @override
  void didUpdateWidget(_ClockPager<T> old) {
    super.didUpdateWidget(old);
    if (widget.view == old.view || !_ctrl.hasClients) return;
    // 넘겨서 바뀐 경우에는 이미 그 쪽이라 움직이지 않는다
    if ((_ctrl.page ?? 0).round() == _index(widget.view)) return;
    _ctrl.animateToPage(
      _index(widget.view),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final d = e.scrollDelta;
    if (d.dx.abs() <= d.dy.abs()) return; // 세로 휠은 바깥 스크롤로
    GestureBinding.instance.pointerSignalResolver.register(
      e,
      (ev) => _onWheel(ev as PointerScrollEvent),
    );
  }

  void _onWheel(PointerScrollEvent e) {
    final last = _wheelLast;
    _wheelLast = e.timeStamp;
    if (last == null || e.timeStamp - last > _wheelQuiet) {
      _wheelAcc = 0;
      _wheelLocked = false;
    }
    if (_wheelLocked) return;
    _wheelAcc += e.scrollDelta.dx;
    if (_wheelAcc.abs() < _wheelThreshold) return;
    _wheelLocked = true;
    // 두 손가락을 왼쪽으로 밀면(dx > 0) 다음 쪽
    final i = _index(widget.view) + (_wheelAcc > 0 ? 1 : -1);
    _wheelAcc = 0;
    if (i < 0 || i >= widget.values.length) return;
    widget.onViewChanged(widget.values[i]);
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _ctrl,
      scrollBehavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      onPageChanged: (i) => widget.onViewChanged(widget.values[i]),
      children: [
        for (final v in widget.values)
          // 쪽 안쪽에서 신호를 먼저 가져가야 PageView보다 앞선다
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerSignal: _onSignal,
            child: widget.pageBuilder(v),
          ),
      ],
    );
  }
}

/// 보기 캡슐 좌우 밀기: 끈 거리가 칸 반 폭을 넘으면 한 칸 옮긴다(속도 무관).
/// 한 번 끄는 동안 한 칸만.
class _CapsuleSwipe extends StatefulWidget {
  const _CapsuleSwipe({
    required this.view,
    required this.onViewChanged,
    required this.child,
  });

  final PomoView view;
  final ValueChanged<PomoView> onViewChanged;
  final Widget child;

  static const threshold = 28.0;

  @override
  State<_CapsuleSwipe> createState() => _CapsuleSwipeState();
}

class _CapsuleSwipeState extends State<_CapsuleSwipe> {
  double _acc = 0;
  bool _moved = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // 끈 거리를 손가락을 댄 곳부터 잰다(터치 여유 거리 포함)
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (_) {
        _acc = 0;
        _moved = false;
      },
      onHorizontalDragUpdate: (d) {
        if (_moved) return;
        _acc += d.delta.dx;
        if (_acc.abs() < _CapsuleSwipe.threshold) return;
        _moved = true;
        // 왼쪽으로 밀면 다음, 오른쪽으로 밀면 이전(끝에서 멈춤)
        final i = widget.view.index + (_acc < 0 ? 1 : -1);
        if (i < 0 || i >= PomoView.values.length) return;
        widget.onViewChanged(PomoView.values[i]);
      },
      child: widget.child,
    );
  }
}

/// 스톱워치 구간 한 줄: 무엇이었는지(이름 칸) · 구간 시간 · 누적 시간
class _StopwatchLapRow extends StatelessWidget {
  const _StopwatchLapRow({
    super.key,
    required this.index,
    required this.lap,
    required this.splitSeconds,
    required this.onRename,
  });

  final int index;
  final LapRecord lap;
  final double splitSeconds;
  final ValueChanged<String> onRename;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: AppTextControllerHost(
              initialValue: lap.name,
              builder: (context, ctrl) => TextFormField(
                controller: ctrl,
                maxLines: 1,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: '구간 ${index + 1}에 한 것',
                ),
                onChanged: onRename,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '${StudyDateUtils.formatClockSeconds(splitSeconds)} · '
              '${StudyDateUtils.formatClockSeconds(lap.elapsedSeconds)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: c.mute,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 대상 칸(누르면 고르기) + 팔레트·전체 화면·설정 아이콘. 세 칸 공통.
/// 높이는 골격의 대상 자리([TrackerSkeleton.targetHeight])를 채운다.
class _TargetRow extends ConsumerWidget {
  const _TargetRow({
    required this.dotColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.paletteTooltip,
    required this.onPalette,
    this.fullscreenEnabled = true,
  });

  final Color dotColor;
  final String title;
  final String subtitle;

  /// null이면 누를 수 없음(시험 진행 중)
  final VoidCallback? onTap;
  final String paletteTooltip;
  final VoidCallback onPalette;

  /// 전체 화면으로 볼 것이 있을 때만(시험은 진행 중에만)
  final bool fullscreenEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notifier = ref.read(appStateProvider.notifier);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              height: TrackerSkeleton.targetHeight,
              padding: const EdgeInsets.symmetric(horizontal: 12),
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
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClippedColumn(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.mute),
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    Icon(LucideIcons.chevronRight, size: 16, color: c.mute),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: paletteTooltip,
          onPressed: onPalette,
          icon: Icon(LucideIcons.palette, size: 21, color: c.ink),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: '전체 화면',
          onPressed: fullscreenEnabled
              ? () => notifier.setTimerFullscreen(true)
              : null,
          icon: Icon(
            LucideIcons.maximize2,
            size: 20,
            color: fullscreenEnabled ? c.ink : c.faint,
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: '타이머 설정',
          onPressed: () {
            notifier.setSettingsAnchor('timer');
            context.push(AppPage.settings.path);
          },
          icon: Icon(LucideIcons.settings, size: 20, color: c.ink),
        ),
      ],
    );
  }
}

/// 조작 버튼 [취소][실행][정지]. 세 칸 모두 같은 크기·같은 자리.
/// 취소·정지는 측정 중에만 켜진다.
class _ControlsRow extends StatelessWidget {
  const _ControlsRow({
    required this.running,
    required this.primaryIcon,
    required this.primaryTooltip,
    required this.onPrimary,
    required this.onCancel,
    required this.onStop,
  });

  final bool running;
  final IconData primaryIcon;
  final String primaryTooltip;
  final VoidCallback onPrimary;
  final VoidCallback onCancel;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CircleActionBtn(
          size: 56,
          backgroundColor: c.surf2,
          foregroundColor: c.ink,
          enabled: running,
          icon: LucideIcons.arrowLeft,
          tooltip: '취소',
          onTap: onCancel,
        ),
        const SizedBox(width: 22),
        _CircleActionBtn(
          size: TrackerSkeleton.controlsHeight,
          backgroundColor: c.pri,
          foregroundColor: c.onPri,
          enabled: true,
          icon: primaryIcon,
          iconSize: 32,
          tooltip: primaryTooltip,
          onTap: onPrimary,
        ),
        const SizedBox(width: 22),
        _CircleActionBtn(
          size: 56,
          backgroundColor: c.surf2,
          foregroundColor: c.ink,
          enabled: running,
          icon: LucideIcons.square,
          tooltip: '정지',
          onTap: onStop,
        ),
      ],
    );
  }
}

/// 숫자 시계: 시계 칸 안에 맞춰 커지고 줄어든다(칸 정중앙)
class _DigitsFit extends StatelessWidget {
  const _DigitsFit({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: FittedBox(fit: BoxFit.contain, child: child),
  );
}

class _CircleActionBtn extends StatelessWidget {
  const _CircleActionBtn({
    super.key,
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

/// 시험 칸. 포모도로·스톱워치와 같은 골격([TrackerSkeleton]).
/// - 시작 전: 대상 칸이나 시작 버튼을 누르면 시험 고르기 창(고르면 시작).
///   첫 템플릿으로 바로 시작하지 않는다.
/// - 시계: 지금 과목(쉬는 시간이면 그 쉬는 시간)의 남은 시간. 막대 | 원 두
///   보기를 좌우로 넘긴다(포모도로 보기와 같은 [_ClockPager]).
/// - 대상: 시험 이름 · n/m교시 · 지금 과목
/// - 옵션: 과목 진행 칩(한 줄, 넘치면 가로 스크롤) + 랩 찍기·과목 건너뛰기
/// - 조작: [취소][이 과목 끝내기 · 쉬는 시간엔 다음 시험 시작 · 시작 전엔 고르기][정지]
/// - 아래: 복합 시험은 타임라인(과목·쉬는 시간 순서) + 전체 진행 막대, 그 아래
///   지금 과목의 랩(시간 체크). 단일 시험은 랩만.
class ExamTimerView extends ConsumerWidget {
  const ExamTimerView({super.key, required VoidCallback this.onCreateTemplate})
    : previewTemplate = null;

  /// 보기 전용 미리보기(나에게 맞추기): 진행 중 시험 대신 [previewTemplate]의
  /// 1교시 시작 상태를 그린다. 없으면 시험을 고르기 전 빈 화면.
  /// 누르기 막기·축소는 감싸는 PreviewFrame이 한다.
  const ExamTimerView.preview({super.key, required this.previewTemplate})
    : onCreateTemplate = null;

  final VoidCallback? onCreateTemplate;
  final ExamTemplate? previewTemplate;

  bool get _isPreview => onCreateTemplate == null;

  /// 시험 고르기 창: 종합(복합)과 과목별(단일)을 나눠 보인다. 고르면 그 시험을
  /// 바로 시작한다. 머리(제목·만들기)는 고정, 목록만 스크롤.
  Future<void> _pickTemplate(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: 560,
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final c = ctx.colors;
          final st = ref.watch(appStateProvider);
          final selected = st.selectedExamTemplate?.id;
          final combined = [
            for (final t in st.examTemplates)
              if (t.kind == .combined) t,
          ];
          final single = [
            for (final t in st.examTemplates)
              if (t.kind == .single) t,
          ];
          Widget title(String text) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.mute,
              ),
            ),
          );
          Widget tile(ExamTemplate tpl) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: ValueKey('exam_tpl_${tpl.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                final notifier = ref.read(appStateProvider.notifier);
                notifier.selectExamTemplate(tpl.id);
                Navigator.of(ctx).pop();
                final block = notifier.startExam(tpl);
                if (block != null && context.mounted) {
                  context.showTrackerBlocked(block);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tpl.id == selected ? c.pri : c.line,
                    width: tpl.id == selected ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tpl.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      [
                        tpl.area,
                        if (tpl.kind == .combined)
                          '${tpl.testOnlyItems.length}과목',
                        '${tpl.totalTestMinutes}분',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ],
                ),
              ),
            ),
          );
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '시험 고르기',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onCreateTemplate!();
                        },
                        icon: const Icon(LucideIcons.plus, size: 18),
                        label: const Text('만들기', maxLines: 1),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                    children: [
                      if (st.examTemplates.isEmpty)
                        Text(
                          '아직 시험 템플릿이 없어요.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: c.mute),
                        ),
                      if (combined.isNotEmpty) ...[
                        title('종합'),
                        for (final t in combined) tile(t),
                      ],
                      if (combined.isNotEmpty && single.isNotEmpty)
                        Divider(
                          key: const ValueKey('exam_tpl_divider'),
                          height: 20,
                          thickness: 1,
                          color: c.line.withValues(alpha: 0.6),
                        ),
                      if (single.isNotEmpty) ...[
                        title('과목별'),
                        for (final t in single) tile(t),
                      ],
                    ],
                  ),
                ),
              ],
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
    // 미리보기는 진행 중 시험을 보지 않고 템플릿의 0단계·0초를 그린다
    final ex = _isPreview ? null : st.activeExamRun;
    // 항목이 없는 템플릿은 미리보기에서 고르기 전 화면으로
    final tpl = _isPreview
        ? (previewTemplate?.items.isEmpty ?? true ? null : previewTemplate)
        : ex?.template;
    final running = tpl != null && (_isPreview || ex != null);
    final stepIndex = ex?.stepIndex ?? 0;

    final tests = tpl?.testOnlyItems ?? const <ExamStepItem>[];
    final step = running ? tpl.items[stepIndex] : null;
    final isTest = step?.isTest ?? true;
    // 지금 몇 번째 과목인지(쉬는 시간이면 막 끝난 과목)
    final currentTestOrder = running ? tpl.testOrderAt(stepIndex) : -1;
    final totalSec = step == null ? 0.0 : step.durationMs / 1000.0;
    final elapsed = ex == null
        ? 0.0
        : ex.stepElapsedMsAt(st.nowEpochMs) / 1000.0;
    final leftSec = (totalSec - elapsed).clamp(0.0, totalSec);
    final stepFraction = totalSec > 0
        ? (elapsed / totalSec).clamp(0.0, 1.0)
        : 0.0;

    void pickOrCreate() {
      if (_isPreview) return;
      if (st.examTemplates.isEmpty) {
        onCreateTemplate!();
      } else {
        _pickTemplate(context, ref);
      }
    }

    final String subtitle;
    if (!running) {
      subtitle = st.examTemplates.isEmpty ? '눌러서 시험 템플릿 만들기' : '눌러서 시험 고르기';
    } else if (isTest) {
      subtitle =
          '${currentTestOrder + 1}/${tests.length}교시 · ${step!.subjectName}';
    } else {
      subtitle = step!.label;
    }

    final target = _TargetRow(
      dotColor:
          nodeDotColor(
            st,
            tpl == null ? null : st.tree.rootNamed(tpl.area)?.id,
          ) ??
          c.line,
      title: tpl?.name ?? '시험 고르기',
      subtitle: subtitle,
      // 시험 중에는 바꾸지 않는다
      onTap: running ? null : pickOrCreate,
      paletteTooltip: '숫자 표시 바꾸기',
      onPalette: () =>
          _NormalTimerView._showSkinPicker(context, ref, st.numberSkin),
      fullscreenEnabled: running,
    );

    final clockText = StudyDateUtils.formatCountdownClock(leftSec);
    final barColor = isTest ? c.pri : c.rest;
    final clock = _ClockPager<ExamView>(
      values: ExamView.values,
      view: st.examView,
      onViewChanged: notifier.setExamView,
      pageBuilder: (v) => switch (v) {
        .bar => _DigitsFit(
          child: _ExamBarClock(
            text: clockText,
            skin: st.numberSkin,
            fraction: stepFraction,
            color: barColor,
            track: c.surf2,
          ),
        ),
        .ring => ExamRingClock(
          text: clockText,
          skin: st.numberSkin,
          fraction: stepFraction,
          color: barColor,
          track: c.surf2,
        ),
      },
    );

    final canLap = running && isTest;
    final options = Row(
      children: [
        Expanded(
          child: Center(
            child: ChipRow(
              spacing: 6,
              center: true,
              children: [
                for (final (idx, tItem) in tests.indexed)
                  _examChip(
                    c,
                    tItem.subjectName!,
                    done:
                        idx < currentTestOrder ||
                        (idx == currentTestOrder && !isTest),
                    now: idx == currentTestOrder && isTest,
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: '랩 찍기',
          visualDensity: VisualDensity.compact,
          onPressed: canLap ? notifier.recordExamLap : null,
          icon: const Icon(LucideIcons.flag, size: 18),
        ),
        IconButton(
          tooltip: '과목 건너뛰기',
          visualDensity: VisualDensity.compact,
          onPressed: canLap
              ? () => _NormalTimerView._confirmSkipExam(context, ref)
              : null,
          icon: const Icon(LucideIcons.skipForward, size: 18),
        ),
      ],
    );

    final controls = _ControlsRow(
      running: running,
      primaryIcon: !running
          ? LucideIcons.play
          : isTest
          ? LucideIcons.pause
          : LucideIcons.play,
      primaryTooltip: !running
          ? '시험 고르기'
          : isTest
          ? '이 과목 끝내기'
          : '다음 시험 시작',
      onPrimary: () {
        if (!running) {
          pickOrCreate();
        } else {
          notifier.advanceExamStep(skipCurrentTest: false);
        }
      },
      onCancel: () =>
          _NormalTimerView._confirmDiscard(context, notifier.discardExam),
      onStop: notifier.stopEntireExam,
    );

    // 아래: 복합 시험은 타임라인(과목이 둘 이상일 때만, issues_1208 H-4) +
    // 전체 진행 막대, 그 아래 지금 과목의 랩
    final laps = ex?.laps ?? const <LapRecord>[];
    final subject = isTest ? step?.subjectName : null;
    final below = ListView(
      key: const ValueKey('exam_below'),
      padding: EdgeInsets.only(bottom: TrackerSkeleton.bottomPadding(context)),
      children: [
        if (running && tpl.kind == .combined) ...[
          if (tests.length > 1) ...[
            _ExamTimeline(
              key: const ValueKey('exam_timeline'),
              items: tpl.items,
              current: stepIndex,
            ),
            const SizedBox(height: 6),
          ],
          _ExamProgressBar(
            key: const ValueKey('exam_overall_progress'),
            fraction: ex?.overallFractionAt(st.nowEpochMs) ?? 0,
            color: c.pri,
            track: c.surf2,
          ),
          const SizedBox(height: 8),
        ],
        for (final (li, lap) in laps.indexed)
          if (subject != null && lap.subject == subject)
            Container(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppTextControllerHost(
                      key: ValueKey('lap_$li'),
                      initialValue: lap.name,
                      builder: (context, ctrl) => TextFormField(
                        controller: ctrl,
                        maxLines: 1,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (v) => notifier.renameExamLap(li, v),
                      ),
                    ),
                  ),
                  Text(
                    StudyDateUtils.formatClockSeconds(lap.elapsedSeconds),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: c.mute,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );

    return TrackerSkeleton(
      clock: clock,
      target: target,
      options: options,
      controls: controls,
      below: below,
    );
  }

  static Widget _examChip(
    AppColors c,
    String name, {
    required bool done,
    required bool now,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      color: done
          ? c.priC
          : now
          ? c.pri
          : c.surf2,
    ),
    child: Text(
      name,
      maxLines: 1,
      style: TextStyle(
        fontSize: 12,
        color: done
            ? c.priText
            : now
            ? c.onPri
            : c.mute,
      ),
    ),
  );
}

/// 시험 진행 막대(높이 6, 둥근 끝). 폭은 부모가 정한다.
class _ExamProgressBar extends StatelessWidget {
  const _ExamProgressBar({
    super.key,
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double fraction;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: Container(
      height: 6,
      color: track,
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(0.0, 1.0),
        heightFactor: 1,
        child: ColoredBox(color: color),
      ),
    ),
  );
}

/// 시험 막대 보기: 남은 시간 숫자, 그 아래 같은 폭의 진행 막대
class _ExamBarClock extends StatelessWidget {
  const _ExamBarClock({
    required this.text,
    required this.skin,
    required this.fraction,
    required this.color,
    required this.track,
  });

  final String text;
  final NumberSkin skin;
  final double fraction;
  final Color color;
  final Color track;

  /// 숫자와 막대 사이 간격
  static const gap = 12.0;

  // 숫자가 Stack의 크기를 정하고, 막대는 그 폭 전체에 아래로 붙는다
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: gap + 6),
        child: DigitalClockDisplay(text: text, skin: skin, large: true),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: _ExamProgressBar(
          key: const ValueKey('exam_progress'),
          fraction: fraction,
          color: color,
          track: track,
        ),
      ),
    ],
  );
}

/// 시험 원 보기: 칸의 짧은 변 지름의 진행 원, 안에 남은 시간 숫자
class ExamRingClock extends StatelessWidget {
  const ExamRingClock({
    super.key,
    required this.text,
    required this.skin,
    required this.fraction,
    required this.color,
    required this.track,
  });

  final String text;
  final NumberSkin skin;
  final double fraction;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, cons) {
      final side = math.max(0.0, math.min(cons.maxWidth, cons.maxHeight));
      final stroke = math.max(4.0, side * 0.04);
      return Center(
        child: SizedBox.square(
          key: const ValueKey('exam_ring'),
          dimension: side,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 선은 원 안쪽으로 그린다(가운데 정렬이면 선 두께 절반이 칸
              // 밖으로 나가 쪽 넘기기 칸에 평평하게 잘린다, issues_1208 AC)
              CircularProgressIndicator(
                value: fraction.clamp(0.0, 1.0),
                strokeWidth: stroke,
                strokeAlign: CircularProgressIndicator.strokeAlignInside,
                color: color,
                backgroundColor: track,
                strokeCap: StrokeCap.round,
              ),
              Padding(
                padding: EdgeInsets.all(side * 0.2),
                child: FittedBox(
                  child: DigitalClockDisplay(
                    text: text,
                    skin: skin,
                    large: true,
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

/// 복합 시험 타임라인: 과목·쉬는 시간 순서를 가로선 위의 점으로, 이름은 점
/// 위에 한 줄(말줄임). 지난 단계는 채운 점, 지금 단계는 프라임 색에 빛,
/// 남은 단계는 빈 점. 칸이 [minSlot]보다 좁아지면 가로로 스크롤하고 지금
/// 단계가 보이게 옮긴다.
class _ExamTimeline extends StatefulWidget {
  const _ExamTimeline({super.key, required this.items, required this.current});

  final List<ExamStepItem> items;
  final int current;

  static const minSlot = 64.0;
  static const height = 44.0;

  @override
  State<_ExamTimeline> createState() => _ExamTimelineState();
}

class _ExamTimelineState extends State<_ExamTimeline> {
  final _scroll = ScrollController();
  double _slot = _ExamTimeline.minSlot;

  @override
  void initState() {
    super.initState();
    _revealCurrent();
  }

  @override
  void didUpdateWidget(_ExamTimeline old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current) _revealCurrent();
  }

  void _revealCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final pos = _scroll.position;
      final target = (widget.current + 0.5) * _slot - pos.viewportDimension / 2;
      _scroll.jumpTo(target.clamp(0.0, pos.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = widget.items;
    return SizedBox(
      height: _ExamTimeline.height,
      child: LayoutBuilder(
        builder: (context, cons) {
          final n = math.max(1, items.length);
          _slot = math.max(_ExamTimeline.minSlot, cons.maxWidth / n);
          return SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: _slot * items.length,
              child: Stack(
                children: [
                  // 가로선: 첫 점부터 마지막 점까지
                  Positioned(
                    left: _slot / 2,
                    right: _slot / 2,
                    bottom: 7,
                    height: 2,
                    child: ColoredBox(color: c.line),
                  ),
                  Row(
                    children: [
                      for (final (i, item) in items.indexed)
                        SizedBox(
                          key: ValueKey('exam_timeline_$i'),
                          width: _slot,
                          child: _slotFor(c, i, item),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slotFor(AppColors c, int i, ExamStepItem item) {
    final now = i == widget.current;
    final done = i < widget.current;
    final dotColor = now
        ? c.pri
        : done
        ? c.priC
        : c.bg;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: now ? FontWeight.w700 : FontWeight.w400,
              color: now
                  ? c.pri
                  : item.isTest
                  ? c.ink
                  : c.mute,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: now ? 14 : 10,
          height: now ? 14 : 10,
          margin: EdgeInsets.only(bottom: now ? 1 : 3),
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
            border: Border.all(color: now || done ? c.pri : c.line, width: 2),
            boxShadow: now
                ? [
                    BoxShadow(
                      color: c.pri.withValues(alpha: 0.5),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        ),
      ],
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
  final _nameCtrl = AppTextEditingController();
  final _minsCtrl = AppTextEditingController(text: '80');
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
    final lanes = [
      for (final l in st.lanes)
        if (st.isPickableNode(l.id)) l,
    ];
    final lane = st.laneById(_selectedLaneId) ?? lanes.firstOrNull;
    final laneId = lane?.id;

    return CustomInputScaffold(
      title: '시험 템플릿 만들기',
      leadText: '과목 노드에 제한 시간을 붙여 단일 시험 템플릿을 만들어요.',
      onExit: widget.onExit,
      saveEnabled: lane != null,
      onSave: () {
        final picked = lane!;
        final name = _nameCtrl.text.trim().isEmpty
            ? picked.shortLabel
            : _nameCtrl.text.trim();
        final mins = int.tryParse(_minsCtrl.text.trim()) ?? 60;
        ref
            .read(appStateProvider.notifier)
            .addExamTemplate(
              name: name,
              area: picked.area,
              laneId: picked.id,
              minutes: mins,
            );
        context.showAppSnackBar('시험 템플릿을 추가했어요.');
        widget.onExit();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSelect<String?>(
            key: const ValueKey('exam_tpl_lane'),
            value: laneId,
            label: '과목 노드',
            items: [for (final l in lanes) (l.id, l.path)],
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
  final _listCtrl = ScrollController();

  @override
  void dispose() {
    _listCtrl.dispose();
    super.dispose();
  }

  /// 하루 요청(대시보드 '오늘 공부 시간')을 받으면 시간순·최근 순으로 두고
  /// 그날 묶음을 맨 위로 보인다.
  void _focusDayIfAsked(AppState st) {
    final day = st.trackerLogFocusDay;
    if (day == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final n = ref.read(appStateProvider.notifier);
      if (ref.read(appStateProvider).trackerLogFocusDay != day) return;
      n.clearTrackerLogFocus();
      setState(() {
        _view = 'time';
        _sort = 'new';
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_listCtrl.hasClients) _listCtrl.jumpTo(0);
        final head = _dayKey(day).currentContext;
        if (head != null) Scrollable.ensureVisible(head);
      });
    });
  }

  /// 하루 묶음 머리 줄 키(하루 번호마다 하나)
  final _dayKeys = <int, GlobalKey>{};
  GlobalKey _dayKey(int day) =>
      _dayKeys.putIfAbsent(day, () => GlobalKey(debugLabel: 'log_day_$day'));

  /// 앱이 죽은 측정을 남긴 뒤 켜지면 그 기록의 고치기 창을 바로 연다.
  /// 닫으면 대시보드로.
  void _openCrashFixIfAny(AppState st) {
    final id = st.crashFixLogId;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final n = ref.read(appStateProvider.notifier);
      if (ref.read(appStateProvider).crashFixLogId != id) return;
      n.clearCrashFix();
      final log = ref
          .read(appStateProvider)
          .trackerLogs
          .where((l) => l.id == id)
          .firstOrNull;
      if (log == null) return;
      await _openEditSheet(log);
      n.selectMainTab(.dash);
    });
  }

  Future<void> _openEditSheet(TrackerLogEntry log) async {
    final saved = await showActionSheet<bool>(
      context,
      builder: (ctx) => _LogEditSheet(log: log),
    );
    if (saved == true && mounted) context.showAppSnackBar('기록을 고쳤어요.');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    // 미리보기(나에게 맞추기) 안에서는 창을 열지 않는다
    if (!PreviewScope.of(context)) {
      _openCrashFixIfAny(st);
      _focusDayIfAsked(st);
    }

    // 한 번 측정(세션) 단위로 묶어 정렬. 세션 안 구간은 시간순.
    final bySession = <String, List<TrackerLogEntry>>{};
    for (final r in st.trackerLogs) {
      bySession.putIfAbsent(r.sessionId, () => []).add(r);
    }
    double len(List<TrackerLogEntry> ss) =>
        ss.fold<double>(0, (a, r) => a + r.durationSeconds);
    final sorted =
        [
          for (final ss in bySession.values)
            ss..sort((a, b) => a.startMs.compareTo(b.startMs)),
        ]..sort((a, b) {
          if (_sort == 'old') return a.first.startMs.compareTo(b.first.startMs);
          if (_sort == 'len') return len(b).compareTo(len(a));
          return b.first.startMs.compareTo(a.first.startMs);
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
                onSelectionChanged: (s) => setState(() {
                  _view = s.first;
                  // 노드별 합계에는 '긴 순'이 없어 많은 순으로
                  if (_view == 'node' && _sort == 'len') _sort = 'new';
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: AppSelect<String>(
                      key: const ValueKey('log_sort'),
                      value: _sort,
                      underline: false,
                      expand: true,
                      alignEnd: true,
                      items: _view == 'time'
                          ? const [
                              ('new', '최근 순'),
                              ('old', '오래된 순'),
                              ('len', '긴 순'),
                            ]
                          : const [('new', '많은 순'), ('old', '적은 순')],
                      onChanged: (v) => setState(() => _sort = v),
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

  /// 구간이 여럿인 세션의 머리 줄: 시작~끝 · 구간 수 · 합
  Widget _sessionHeader(AppColors c, List<TrackerLogEntry> ses) {
    // 세션 범위: 가장 이른 시작 ~ 가장 늦은 끝(구간 순서와 상관없이)
    final ends = [for (final r in ses) ?r.endMs];
    final end = ends.isEmpty ? null : ends.reduce(math.max);
    final total = ses.fold<double>(0, (a, r) => a + r.durationSeconds);
    return Container(
      key: ValueKey('log_session_${ses.first.sessionId}'),
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${StudyDateUtils.formatHmFromEpochMs(ses.first.startMs)}~${end != null ? StudyDateUtils.formatHmFromEpochMs(end) : '??:??'} · 구간 ${ses.length}개',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
          ),
          Text(
            StudyDateUtils.formatDurationSeconds(total),
            maxLines: 1,
            style: TextStyle(fontSize: 12.5, color: c.mute),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeLogList(
    AppColors c,
    AppState st,
    List<List<TrackerLogEntry>> sorted,
    AppStateNotifier notifier,
  ) {
    // 하루 묶음은 하루 시작 시각 기준(새벽 기록은 전날)
    final grouped = <int, List<List<TrackerLogEntry>>>{};
    for (final ses in sorted) {
      grouped.putIfAbsent(st.dayOf(ses.first.startMs), () => []).add(ses);
    }

    return ListView(
      controller: _listCtrl,
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            key: _dayKey(entry.key),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  StudyDateUtils.formatMonthDayWeek(entry.key),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  '${StudyDateUtils.formatDurationSeconds(_coveredSeconds(entry.value.expand((ses) => ses)))} 공부',
                  style: TextStyle(fontSize: 12, color: c.mute),
                ),
              ],
            ),
          ),
          for (final ses in entry.value) ...[
            if (ses.length > 1) _sessionHeader(c, ses),
            for (final r in ses)
              Padding(
                padding: EdgeInsets.only(left: ses.length > 1 ? 16 : 0),
                child: InkWell(
                  key: ValueKey('log_${r.id}'),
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
                            color:
                                nodeDotColor(st, r.nodeId) ??
                                Colors.transparent,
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
                                    ? StudyDateUtils.formatHmFromEpochMs(
                                        r.endMs!,
                                      )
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
                                st.nodePath(r.nodeId),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: r.nodeId != null ? c.ink : c.amber,
                                ),
                              ),
                              Text(
                                r.crashed
                                    ? '앱이 꺼져서 끝 시간이 비어 있어요 · 눌러서 고치기'
                                    : '${r.title.isNotEmpty ? r.title : (r.nodeId != null ? '한 일' : '등록하면 플래너의 "한 일"이 돼요')}${r.isExam ? ' · 시험 (공부 시간 아님)' : ''}',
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
                            StudyDateUtils.formatDurationSeconds(
                              r.durationSeconds,
                            ),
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
                              final d = st.dayOf(r.startMs);
                              notifier.navigateTo(
                                mainTab: .planner,
                                plannerSub: .planner,
                                plannerMode: .view,
                                jumpDay: d,
                                viaShortcut: true,
                              );
                              context.showAppSnackBar(
                                '플래너의 ${StudyDateUtils.formatMonthDayWeek(d)}로 왔어요.',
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
              ),
          ],
        ],
      ],
    );
  }

  /// 측정 구간들이 덮는 시간(초). 겹치는 시간은 한 번(시험 제외).
  static double _coveredSeconds(Iterable<TrackerLogEntry> logs) =>
      coveredMinutes([
        for (final r in logs)
          if (r.endMs case final end? when !r.isExam && end > r.startMs)
            (
              day: 0,
              nodeId: r.nodeId,
              fromMs: r.startMs,
              toMs: end,
              fromTracker: true,
            ),
      ]) *
      60;

  Widget _buildNodeSummaryList(AppColors c, AppState st) {
    // 노드별 측정 시간: 노드 안에서 겹치는 시간은 한 번(통계와 같은 계산)
    final done = [
      for (final r in st.trackerLogs)
        if (r.endMs != null) r,
    ];
    final first = done.isEmpty
        ? 0
        : done.map((r) => st.dayOf(r.startMs)).reduce(math.min);
    final last = done.isEmpty
        ? -1
        : done.map((r) => st.dayOf(r.endMs! - 1)).reduce(math.max);
    final study = minutesByNode(st, first, last, trackerOnly: true);
    final exam = minutesByNode(st, first, last, exam: true);
    final map = <String, ({Color color, double studySec, double examSec})>{};
    for (final id in {...study.keys, ...exam.keys}) {
      map[st.nodePath(id)] = (
        color: nodeDotColor(st, id) ?? c.faint,
        studySec: (study[id] ?? 0) * 60,
        examSec: (exam[id] ?? 0) * 60,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                // 막대 폭은 실제 받은 폭 × 비율(Row 안 FractionallySizedBox는
                // 폭 제약이 없어 무한 폭 오류가 난다)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    height: 8,
                    color: c.surf2,
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final studyW =
                            box.maxWidth *
                            (e.value.studySec / maxSec).clamp(0.0, 1.0);
                        final examW = math.min(
                          box.maxWidth - studyW,
                          box.maxWidth *
                              (e.value.examSec / maxSec).clamp(0.0, 1.0),
                        );
                        return Row(
                          children: [
                            if (studyW > 0)
                              SizedBox(
                                width: studyW,
                                child: Container(color: e.value.color),
                              ),
                            if (examW > 0)
                              SizedBox(
                                width: examW,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: e.value.color.withValues(alpha: 0.3),
                                    border: Border.all(color: e.value.color),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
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
  static const _resultButtonsHeight = 48.0;

  TrackerTarget? _target;

  @override
  void initState() {
    super.initState();
    _target = widget.result.target;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final res = widget.result;

    final levels = res.isExam
        ? const <LevelTime>[]
        : levelTimes(st.tree, res.segments);
    final hasAnyTarget = _target != null && _target!.hasAny;
    final canRegister = res.canRegisterWith(_target);

    // 가운데 팝업: 폭 최대 560, 높이 화면의 90%까지. 내용만 스크롤하고
    // 버튼은 오른쪽 아래에 떠 있게 고정(마지막 줄이 가리지 않게 아래 여백).
    // 덮개는 본문 끝까지 그리고, 창은 본문에 남은 안전 영역 인셋 안에 둔다.
    final maxH = MediaQuery.sizeOf(context).height * 0.9;
    return Container(
      color: Colors.black.withValues(alpha: 0.42),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12).add(MediaQuery.paddingOf(context)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: maxH),
        child: Material(
          key: const ValueKey('stop_result_dialog'),
          color: c.bg,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              SingleChildScrollView(
                key: const ValueKey('stop_result_scroll'),
                padding: const EdgeInsets.fromLTRB(
                  22,
                  20,
                  22,
                  _resultButtonsHeight + 28,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        row.subjectName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: row.skipped ? c.mute : c.ink,
                                          decoration: row.skipped
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        row.skipped
                                            ? '건너뜀'
                                            : (row.usedSeconds != null
                                                  ? '${StudyDateUtils.formatClockSeconds(row.usedSeconds!)} / ${row.plannedMinutes}:00'
                                                  : '—'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: c.mute,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 6),
                            AllowWrap(
                              child: Text(
                                '시험 시간은 같은 노드에 기록되지만 공부 시간으로 세지 않아요.',
                                style: TextStyle(fontSize: 12, color: c.mute),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // 계층별 시간: 이번 세션에 거친 노드와 조상, 노드마다 자기와
                    // 자손에서 잰 시간
                    if (levels.length > 1) ...[
                      const SizedBox(height: 14),
                      Text(
                        '계층별 시간',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.mute,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        key: const ValueKey('result_levels'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            for (final lv in levels)
                              Padding(
                                key: ValueKey('result_level_${lv.node.id}'),
                                padding: EdgeInsets.only(
                                  left: lv.depth * 14.0,
                                  top: 5,
                                  bottom: 5,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        lv.node.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: c.ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      StudyDateUtils.formatDurationSeconds(
                                        lv.seconds,
                                      ),
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: c.ink,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    // 스톱워치 구간: 저장 전에 무엇이었는지 적거나 고친다
                    if (!res.isExam && res.laps.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        '구간 ${res.laps.length}개',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.mute,
                        ),
                      ),
                      for (final (idx, lap) in res.laps.indexed)
                        _StopwatchLapRow(
                          key: ValueKey('result_lap_${res.startMs}_$idx'),
                          index: idx,
                          lap: lap,
                          splitSeconds:
                              lap.elapsedSeconds -
                              (idx == 0
                                  ? 0.0
                                  : res.laps[idx - 1].elapsedSeconds),
                          onRename: (v) => notifier.renameStopwatchLap(idx, v),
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
                          start: _target?.nodeId,
                        );
                        if (picked != null) {
                          setState(() => _target = picked);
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                            Text(
                              hasAnyTarget
                                  ? '눌러서 바꾸기'
                                  : '영역이나 계획을 고르면 플래너에 "한 일"로 등록돼요',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: c.mute),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                height: _resultButtonsHeight,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: DecoratedBox(
                    key: const ValueKey('stop_result_buttons'),
                    decoration: BoxDecoration(
                      color: c.bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    // 버튼은 한 줄. 좁으면 버튼 글자가 말줄임.
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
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
                              onPressed: !canRegister
                                  ? null
                                  : () {
                                      notifier.finalizeStopResult(
                                        registerToPlanner: true,
                                        chosenTarget: _target,
                                      );
                                      context.showAppSnackBar(
                                        '플래너에 "한 일"로 등록했어요.',
                                      );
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
                    ),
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

/// ver.1.0.1 전체 화면 타이머 오버레이 (수동 90° 회전 + 화면 켜짐 유지 표시 + 터치 시 3.5초간 컨트롤 표시)
class FullscreenTimerOverlay extends ConsumerStatefulWidget {
  const FullscreenTimerOverlay({super.key});

  /// 전체화면 시계(원판·LED 숫자·시험)가 화면 짧은 변에서 차지하는 비율.
  /// 세로·가로·회전 모두 이 값 하나로 크기를 정한다.
  static const double clockRatio = 0.85;

  /// 시계 칸(한 변 = 짧은 변 × [clockRatio]인 정사각형)
  static const clockKey = ValueKey('fullscreen_clock');

  /// 위 바·아래 버튼 뒤 반투명 배경(시계와 겹쳐도 읽히고 눌리게)
  static const scrimColor = Color(0xB30B0D12);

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
      child: ColoredBox(
        color: const Color(0xFF0B0D12),
        // 돌렸으면 돌린 뒤의 칸. 시계는 안전 영역과 상관없이 화면 가운데에,
        // 크기는 짧은 변 × [FullscreenTimerOverlay.clockRatio]로만 정한다
        // (위 바·아래 버튼은 시계 위에 떠 있고 자리를 따로 비우지 않는다).
        child: LayoutBuilder(
          builder: (context, cons) {
            final side =
                math.min(cons.maxWidth, cons.maxHeight) *
                FullscreenTimerOverlay.clockRatio;
            return Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: SizedBox.square(
                    key: FullscreenTimerOverlay.clockKey,
                    dimension: side,
                    child: isExam
                        ? _buildExamFullscreenCenter(st)
                        : _buildNormalFullscreenCenter(st, timerSvc),
                  ),
                ),
                SafeArea(
                  child: Stack(
                    children: [
                      // 상단 바 (대상 경로 / 화면 켜짐 유지 / 회전 / 나가기)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        child: _autoHide(
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              color: FullscreenTimerOverlay.scrimColor,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 4, 10, 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      isExam
                                          ? st.activeExamRun!.template.name
                                          : st.formatTargetPath(
                                              st.trackerTarget,
                                            ),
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
                                        onPressed:
                                            notifier.toggleFullscreenRotation,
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
                      ),
                      // 하단 조작 버튼
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 36,
                        child: _autoHide(
                          Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: FullscreenTimerOverlay.scrimColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: isExam
                                    ? _fullscreenExamControls(st, notifier)
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _CircleActionBtn(
                                            size: 56,
                                            backgroundColor: const Color(
                                              0xFF1D212B,
                                            ),
                                            foregroundColor: Colors.white,
                                            enabled: st.activeRun != null,
                                            icon: LucideIcons.square,
                                            tooltip: '정지',
                                            onTap: notifier.stopActiveTimer,
                                          ),
                                          const SizedBox(width: 24),
                                          _CircleActionBtn(
                                            size: 80,
                                            backgroundColor:
                                                AppColors.primaryColor,
                                            foregroundColor: Colors.white,
                                            enabled: true,
                                            icon:
                                                (st.activeRun == null ||
                                                    st.activeRun!.paused)
                                                ? LucideIcons.play
                                                : LucideIcons.pause,
                                            iconSize: 32,
                                            tooltip: '시작/일시정지',
                                            onTap: notifier
                                                .startOrTogglePauseTimer,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    if (st.isFullscreenRotated) {
      content = RotatedBox(quarterTurns: 1, child: content);
    }
    return Scaffold(backgroundColor: const Color(0xFF0B0D12), body: content);
  }

  /// 시험 조작(일반 화면과 같은 뜻): 과목 넘기기(확인 창), 가운데 버튼은
  /// 과목이면 이 과목 끝내기(일시정지 모양, J-4), 쉬는 시간이면 다음 시험 시작
  Widget _fullscreenExamControls(AppState st, AppStateNotifier notifier) {
    final ex = st.activeExamRun!;
    final isTest = st.activeExamTemplate?.items[ex.stepIndex].isTest ?? false;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircleActionBtn(
          key: const ValueKey('fs_exam_skip'),
          size: 56,
          backgroundColor: const Color(0xFF1D212B),
          foregroundColor: Colors.white,
          enabled: isTest,
          icon: LucideIcons.skipForward,
          tooltip: '과목 건너뛰기',
          onTap: () => _NormalTimerView._confirmSkipExam(context, ref),
        ),
        const SizedBox(width: 24),
        _CircleActionBtn(
          key: const ValueKey('fs_exam_primary'),
          size: 80,
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          enabled: true,
          icon: isTest ? LucideIcons.pause : LucideIcons.play,
          iconSize: 32,
          tooltip: isTest ? '이 과목 끝내기' : '다음 시험 시작',
          onTap: () => notifier.advanceExamStep(skipCurrentTest: false),
        ),
      ],
    );
  }

  /// 자동 숨김(탭하면 다시 보임). 숨으면 누를 수 없다.
  Widget _autoHide(Widget child) => AnimatedOpacity(
    opacity: _controlsVisible ? 1.0 : 0.0,
    duration: const Duration(milliseconds: 250),
    child: IgnorePointer(ignoring: !_controlsVisible, child: child),
  );

  /// 정사각 시계 칸을 채운다: 원판은 한 변, 숫자는 폭이 한 변에 맞게 커짐
  Widget _buildNormalFullscreenCenter(AppState st, dynamic timerSvc) {
    final (rf, rb, _) = timerSvc.resolveFocusBreak(
      nodeId: st.trackerTarget?.nodeId,
      tree: st.tree,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );
    final fMin = st.activeRun?.focusMin ?? rf;
    final bMin = st.activeRun?.breakMin ?? rb;
    final isStopwatch = st.activeRun?.kind == TimerKind.stopwatch;
    final computed = timerSvc.computeView(
      kind: isStopwatch ? TimerKind.stopwatch : TimerKind.pomo,
      withBreak: st.pomoBreak,
      run: st.activeRun,
      nowMs: st.nowEpochMs,
      effectiveFocusMin: fMin,
      effectiveBreakMin: bMin,
    );
    if (!isStopwatch && st.pomoView == .dial) {
      return LayoutBuilder(
        builder: (context, cons) => Center(
          child: PomodoroDiscWidget(
            fraction: computed.fraction,
            lap: computed.lap,
            isBreak: computed.isBreak,
            stars: computed.stars,
            size: math.max(0.0, math.min(cons.maxWidth, cons.maxHeight)),
            pair: st.pomoPair,
            auraEnabled: st.pomoAuraEnabled,
            darkSurfaceOverride: const Color(0xFF1D212B),
            fitTicks: true,
          ),
        ),
      );
    }
    return FittedBox(
      fit: BoxFit.contain,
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
    final step = ex.template.items[ex.stepIndex];
    final leftSec =
        (step.durationMs - ex.stepElapsedMsAt(st.nowEpochMs)) / 1000.0;

    return FittedBox(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            step.label,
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
      ),
    );
  }
}

/// 위젯 테스트용: 시험 템플릿 만들기 화면을 바로 띄운다.
@visibleForTesting
Widget debugCreateExamTemplateScreen() =>
    _CreateExamTemplateScreen(onExit: () {});

/// 측정 기록 고치기(issues_1208 T-3): 시작·끝을 각각 일시로. 자정·하루 시작
/// 시각을 넘는 기록도 그대로 넣는다. 저장하면 true로 닫힌다.
class _LogEditSheet extends ConsumerStatefulWidget {
  const _LogEditSheet({required this.log});

  final TrackerLogEntry log;

  @override
  ConsumerState<_LogEditSheet> createState() => _LogEditSheetState();
}

class _LogEditSheetState extends ConsumerState<_LogEditSheet> {
  // 끝: 있으면 그 시각, 앱이 죽은 기록이면 마지막으로 살아 있던 시각, 그것도
  // 모르면 비워 둔다(지어내지 않음)
  late final _range = DateTimeRangeController(
    startMs: widget.log.startMs,
    endMs: widget.log.endMs ?? widget.log.lastAliveMs,
  )..addListener(_changed);

  void _changed() => setState(() {});

  @override
  void dispose() {
    _range
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appStateProvider);
    final log = widget.log;
    final error = _range.errorOf(noFutureAfterMs: st.nowEpochMs);
    final r = _range.range;
    // 다른 측정 기록과 겹치면 알림(저장은 막지 않음)
    final overlap =
        r != null &&
        st.trackerLogs.any(
          (o) =>
              o.sessionId != log.sessionId &&
              o.endMs != null &&
              r.startMs < o.endMs! &&
              r.endMs > o.startMs,
        );
    return ActionSheet(
      title: '기록 고치기',
      description: log.registered ? '플래너와 공유된 기록이라 고치면 양쪽에 반영돼요' : null,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('취소', maxLines: 1),
        ),
        FilledButton(
          key: const ValueKey('log_edit_save'),
          onPressed: error != null
              ? null
              : () {
                  ref
                      .read(appStateProvider.notifier)
                      .editTrackerLog(
                        logId: log.id,
                        startMs: r!.startMs,
                        endMs: r.endMs,
                      );
                  Navigator.of(context).pop(true);
                },
          child: const Text('저장', maxLines: 1),
        ),
      ],
      children: [
        DateTimeRangeFields(
          controller: _range,
          keyPrefix: 'log_edit',
          error: error,
          warning: overlap ? '다른 기록과 겹쳐요. 저장은 돼요.' : null,
        ),
      ],
    );
  }
}
