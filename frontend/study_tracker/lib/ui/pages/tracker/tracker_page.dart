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
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../feature/timer/provider/timer_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../../models/node_tree.dart';
import '../../../models/tracker_levels.dart';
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
      lanes: st.lanes,
      areaTimers: st.areaTimers,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );
    final focusMin = run?.focusMin ?? resolvedFocus;
    final breakMin = run?.breakMin ?? resolvedBreak;

    final computed = timerSvc.computeView(
      kind: isStopwatch ? .stopwatch : .pomo,
      pomoMode: st.pomoMode,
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
        : _PomoClockPager(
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

    // 측정 중이고 재는 노드가 있으면 루트부터 지금 노드까지 계층별 시간
    final showLevels = run != null && st.tree.contains(target?.nodeId);
    final bottomPad = TrackerSkeleton.bottomPadding(context);

    // 아래 영역
    // - 포모도로: 보기 캡슐(원판 | 카운트다운, 아이콘만). 눌러서 고르거나
    //   캡슐·시계를 좌우로 밀어 옮긴다. 측정 중이면 그 아래 계층별 시간.
    // - 스톱워치: 끊은 구간. 무엇이었는지 바로 적거나 나중에 고친다. 최신이 맨 위.
    final Widget below;
    if (isStopwatch) {
      final laps = run?.laps ?? const <LapRecord>[];
      below = ListView.builder(
        key: const ValueKey('sw_lap_list'),
        padding: EdgeInsets.only(bottom: bottomPad),
        itemCount: laps.length,
        itemBuilder: (context, i) {
          final idx = laps.length - 1 - i;
          final lap = laps[idx];
          return _StopwatchLapRow(
            // 구간 번호로 묶어 새 구간이 위에 들어와도 입력칸 상태가 섞이지 않게
            key: ValueKey('sw_lap_${run!.startMs}_$idx'),
            index: idx,
            lap: lap,
            splitSeconds:
                lap.elapsedSeconds -
                (idx == 0 ? 0.0 : laps[idx - 1].elapsedSeconds),
            onRename: (v) => notifier.renameStopwatchLap(idx, v),
          );
        },
      );
    } else {
      below = SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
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
            if (showLevels) ...[
              const SizedBox(height: 14),
              const _LevelTimes(),
            ],
          ],
        ),
      );
    }

    return TrackerSkeleton(
      clock: clock,
      target: targetRow,
      // 옵션 줄(포모도로: 사이클|무중단, 스톱워치: 구간 기록)
      options: Center(
        child: _buildFixedHeightOptionRow(context, c, st, notifier),
      ),
      controls: controls,
      below: below,
    );
  }

  /// 고정 40dp 옵션 줄
  /// - 포모도로 칸(원판·카운트다운 공통): 시간 규격 사이클 | 무중단. 두 칸 같은 폭.
  /// - 스톱워치 칸: 구간 기록(측정 중, 일시정지 아닐 때만)
  Widget _buildFixedHeightOptionRow(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    if (st.trackerSubTab == .stopwatch) {
      final run = st.activeRun;
      return OutlinedButton.icon(
        onPressed: (run == null || run.paused)
            ? null
            : notifier.recordStopwatchLap,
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
      );
    }
    // 포모도로 칸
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
}

/// 포모도로 시계 두 쪽(원판 | 카운트다운)을 넘기는 PageView.
/// - 터치·마우스 드래그, 네이티브 트랙패드(PanZoom)는 PageView 드래그로 손가락을
///   따라 움직이고 쪽에 맞춰 멈춘다.
/// - 웹 트랙패드는 휠 신호(PointerScrollEvent)로 들어와 PageView가 쪽에 맞춰
///   멈추지 않으므로, 가로 성분이 큰 신호를 가져와 한 번에 한 쪽씩 넘긴다.
/// - 보기 캡슐로 고르면 그 쪽으로 넘어가고, 넘기면 캡슐 선택이 따라 바뀐다.
class _PomoClockPager extends StatefulWidget {
  const _PomoClockPager({
    required this.view,
    required this.onViewChanged,
    required this.pageBuilder,
  });

  final PomoView view;
  final ValueChanged<PomoView> onViewChanged;
  final Widget Function(PomoView view) pageBuilder;

  /// 휠 신호가 이만큼(가로) 쌓이면 한 쪽 넘김
  static const wheelThreshold = 40.0;

  /// 신호가 이만큼 끊기면 다음 넘김을 받음(그 전 신호는 관성으로 보고 버림)
  static const wheelQuiet = Duration(milliseconds: 250);

  @override
  State<_PomoClockPager> createState() => _PomoClockPagerState();
}

class _PomoClockPagerState extends State<_PomoClockPager> {
  late final _ctrl = PageController(initialPage: widget.view.index);
  double _wheelAcc = 0;
  bool _wheelLocked = false;
  Duration? _wheelLast;

  @override
  void didUpdateWidget(_PomoClockPager old) {
    super.didUpdateWidget(old);
    if (widget.view == old.view || !_ctrl.hasClients) return;
    // 넘겨서 바뀐 경우에는 이미 그 쪽이라 움직이지 않는다
    if ((_ctrl.page ?? 0).round() == widget.view.index) return;
    _ctrl.animateToPage(
      widget.view.index,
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
    if (last == null || e.timeStamp - last > _PomoClockPager.wheelQuiet) {
      _wheelAcc = 0;
      _wheelLocked = false;
    }
    if (_wheelLocked) return;
    _wheelAcc += e.scrollDelta.dx;
    if (_wheelAcc.abs() < _PomoClockPager.wheelThreshold) return;
    _wheelLocked = true;
    // 두 손가락을 왼쪽으로 밀면(dx > 0) 다음 쪽
    final i = widget.view.index + (_wheelAcc > 0 ? 1 : -1);
    _wheelAcc = 0;
    if (i < 0 || i >= PomoView.values.length) return;
    widget.onViewChanged(PomoView.values[i]);
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _ctrl,
      scrollBehavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      onPageChanged: (i) => widget.onViewChanged(PomoView.values[i]),
      children: [
        for (final v in PomoView.values)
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

enum _LevelStop { thisLevel, all }

/// 계층별 시간: 루트부터 지금 재는 노드까지 들여쓰기. 계층마다 이번 세션에서
/// 그 노드와 자손을 잰 시간과 멈춤 버튼. 루트의 멈춤은 바로 모두 멈추기.
class _LevelTimes extends ConsumerWidget {
  const _LevelTimes();

  static const rowHeight = 40.0;
  static const indent = 18.0;

  Future<void> _stop(
    BuildContext context,
    AppStateNotifier notifier,
    TreeNode node,
  ) async {
    if (node.isRoot) {
      notifier.stopLevel(node.id);
      return;
    }
    final c = context.colors;
    Widget choice(String label, String sub, _LevelStop v, BuildContext ctx) =>
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(v),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              alignment: Alignment.centerLeft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                ),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.mute),
                ),
              ],
            ),
          ),
        );
    final picked = await showDialog<_LevelStop>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${node.name} 멈추기',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AllowWrap(child: Text('어디까지 멈출까요?')),
            const SizedBox(height: 14),
            choice('이 계층만 멈추기', '위 계층은 계속 재요', .thisLevel, ctx),
            const SizedBox(height: 8),
            choice('모두 멈추기', '결과 창으로', .all, ctx),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
        ],
      ),
    );
    switch (picked) {
      case .thisLevel:
        notifier.stopLevel(node.id);
      case .all:
        notifier.stopActiveTimer();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final chain = st.tree.ancestors(st.trackerTarget?.nodeId);
    if (st.activeRun == null || chain.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('level_times'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        for (final (depth, n) in chain.indexed)
          Container(
            key: ValueKey('level_row_${n.id}'),
            height: rowHeight,
            margin: EdgeInsets.only(left: depth * indent, bottom: 6),
            padding: const EdgeInsets.only(left: 10, right: 2),
            decoration: BoxDecoration(
              color: n.isRoot ? c.surf : null,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: nodeDotColor(st, n.id) ?? c.line,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    n.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.ink),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  StudyDateUtils.formatClockSeconds(
                    notifier.sessionSecondsUnder(n.id),
                  ),
                  key: ValueKey('level_time_${n.id}'),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 18,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                IconButton(
                  tooltip: '${n.name} 멈추기',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(LucideIcons.square, size: 16, color: c.ink),
                  onPressed: () => _stop(context, notifier, n),
                ),
              ],
            ),
          ),
      ],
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
            child: TextFormField(
              initialValue: lap.name,
              maxLines: 1,
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: '구간 ${index + 1}에 한 것',
              ),
              onChanged: onRename,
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
    this.primaryEnabled = true,
  });

  final bool running;
  final IconData primaryIcon;
  final String primaryTooltip;
  final VoidCallback onPrimary;
  final bool primaryEnabled;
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
          icon: LucideIcons.x,
          tooltip: '취소',
          onTap: onCancel,
        ),
        const SizedBox(width: 22),
        _CircleActionBtn(
          size: TrackerSkeleton.controlsHeight,
          backgroundColor: c.pri,
          foregroundColor: c.onPri,
          enabled: primaryEnabled,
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
/// - 시계: 남은 시간 + 진행 막대
/// - 대상: 시험 이름 · n/m교시 · 지금 과목. 시작 전에는 눌러서 템플릿 고르기.
/// - 옵션: 과목 진행 칩(한 줄, 넘치면 가로 스크롤) + 랩 찍기·과목 건너뛰기
/// - 조작: [취소][이 과목 끝내기 · 쉬는 시간엔 다음 시험 시작 · 시작 전엔 시작][정지]
/// - 아래: 과목별 결과(그 과목의 랩 포함)
class _ExamTimerView extends ConsumerWidget {
  const _ExamTimerView({required this.onCreateTemplate});

  final VoidCallback onCreateTemplate;

  /// 템플릿 고르기: 종합(복합)과 과목별(단일)을 나눠 보인다.
  /// 머리(제목·만들기)는 고정, 목록만 스크롤.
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
                ref.read(appStateProvider.notifier).selectExamTemplate(tpl.id);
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
                          onCreateTemplate();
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
    final ex = st.activeExamRun;
    final tpl = ex != null ? st.activeExamTemplate : st.selectedExamTemplate;
    final running = ex != null && tpl != null;

    final tests = tpl?.testOnlyItems ?? const <ExamStepItem>[];
    final step = running ? tpl.items[ex.stepIndex] : tests.firstOrNull;
    final isTest = step?.isTest ?? true;
    // 지금 몇 번째 과목인지(쉬는 시간이면 막 끝난 과목)
    final currentTestOrder = running ? tpl.testOrderAt(ex.stepIndex) : -1;
    final totalSec = step == null ? 0.0 : step.durationMs / 1000.0;
    final elapsed = running
        ? ((st.nowEpochMs - ex.stepStartMs) / 1000.0).clamp(0.0, totalSec)
        : 0.0;
    final leftSec = (totalSec - elapsed).clamp(0.0, totalSec);

    final String subtitle;
    if (tpl == null) {
      subtitle = '눌러서 시험 템플릿 만들기';
    } else if (!running) {
      subtitle = '${tests.length}과목 · ${tpl.totalTestMinutes}분 · 눌러서 바꾸기';
    } else if (isTest) {
      subtitle =
          '${currentTestOrder + 1}/${tests.length}교시 · ${step!.subjectName}';
    } else {
      subtitle = step!.breakLabel ?? '쉬는 시간';
    }

    final target = _TargetRow(
      dotColor:
          nodeDotColor(
            st,
            tpl == null ? null : st.tree.rootNamed(tpl.area)?.id,
          ) ??
          c.line,
      title: tpl?.name ?? '시험 템플릿이 없어요',
      subtitle: subtitle,
      // 시험 중에는 바꾸지 않는다
      onTap: running
          ? null
          : tpl == null
          ? onCreateTemplate
          : () => _pickTemplate(context, ref),
      paletteTooltip: '숫자 표시 바꾸기',
      onPalette: () =>
          _NormalTimerView._showSkinPicker(context, ref, st.numberSkin),
      fullscreenEnabled: running,
    );

    final clock = _DigitsFit(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DigitalClockDisplay(
            text: StudyDateUtils.formatCountdownClock(leftSec),
            skin: st.numberSkin,
            large: true,
          ),
          const SizedBox(height: 12),
          SizedBox(
            key: const ValueKey('exam_progress'),
            width: 240,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: totalSec > 0 ? (elapsed / totalSec).clamp(0.0, 1.0) : 0,
                backgroundColor: c.surf2,
                color: isTest ? c.pri : c.rest,
              ),
            ),
          ),
        ],
      ),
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
              ? () => notifier.advanceExamStep(skipCurrentTest: true)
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
          ? LucideIcons.check
          : LucideIcons.play,
      primaryTooltip: !running
          ? '시작'
          : isTest
          ? '이 과목 끝내기'
          : '다음 시험 시작',
      primaryEnabled: tpl != null && tests.isNotEmpty,
      onPrimary: () {
        if (!running) {
          final block = tpl == null ? null : notifier.startExam(tpl);
          if (block != null) context.showTrackerBlocked(block);
        } else {
          notifier.advanceExamStep(skipCurrentTest: false);
        }
      },
      onCancel: () =>
          _NormalTimerView._confirmDiscard(context, notifier.discardExam),
      onStop: notifier.stopEntireExam,
    );

    // 과목별 결과: 끝난 과목은 쓴 시간, 지금 과목은 진행 중, 남은 과목은 정해진 시간.
    // 랩은 그 과목 아래.
    final laps = ex?.laps ?? const <LapRecord>[];
    final below = ListView(
      key: const ValueKey('exam_result_list'),
      padding: EdgeInsets.only(bottom: TrackerSkeleton.bottomPadding(context)),
      children: [
        for (final (idx, tItem) in tests.indexed) ...[
          _examOutcomeRow(
            c,
            tItem,
            outcome: running && idx < ex.outcomes.length
                ? ex.outcomes[idx]
                : null,
            now: idx == currentTestOrder && isTest,
          ),
          for (final (li, lap) in laps.indexed)
            if (lap.subject == tItem.subjectName)
              Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: ValueKey('lap_$li'),
                        initialValue: lap.name,
                        maxLines: 1,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onChanged: (v) => notifier.renameExamLap(li, v),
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

  static Widget _examOutcomeRow(
    AppColors c,
    ExamStepItem item, {
    required ExamOutcomeRow? outcome,
    required bool now,
  }) {
    final String status;
    if (now) {
      status = '진행 중 · ${item.minutes}분';
    } else if (outcome?.skipped ?? false) {
      status = '건너뜀';
    } else if (outcome?.usedSeconds != null) {
      status =
          '${StudyDateUtils.formatDurationSeconds(outcome!.usedSeconds!)} / ${item.minutes}분';
    } else {
      status = '${item.minutes}분';
    }
    return Container(
      height: 40,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.subjectName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: now ? FontWeight.w600 : FontWeight.w400,
                color: c.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: now ? c.pri : c.mute,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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
    final laneId = _selectedLaneId ?? st.lanes.firstOrNull?.id;
    final lane = st.laneById(laneId) ?? st.lanes.firstOrNull;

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
    final startStr = StudyDateUtils.formatHmFromEpochMs(log.startMs);
    // 끝: 있으면 그 시각, 앱이 죽은 기록이면 마지막으로 살아 있던 시각, 그것도
    // 모르면 비워 둔다(지어내지 않음)
    final endAt = log.endMs ?? log.lastAliveMs;
    final endStr = endAt != null
        ? StudyDateUtils.formatHmFromEpochMs(endAt)
        : '';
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
                AllowWrap(
                  child: Text(
                    '${StudyDateUtils.formatYmdWeekFromEpochMs(log.startMs)}${log.registered ? ' · 플래너와 공유된 기록이라 고치면 양쪽에 반영돼요' : ''}',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                ),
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
                        final newStart =
                            DateTime.utc(
                                  baseKst.year,
                                  baseKst.month,
                                  baseKst.day,
                                  sMin ~/ 60,
                                  sMin % 60,
                                )
                                .subtract(const Duration(hours: 9))
                                .millisecondsSinceEpoch;
                        final newEnd =
                            DateTime.utc(
                                  baseKst.year,
                                  baseKst.month,
                                  baseKst.day,
                                  eMin ~/ 60,
                                  eMin % 60,
                                )
                                .subtract(const Duration(hours: 9))
                                .millisecondsSinceEpoch;

                        ref
                            .read(appStateProvider.notifier)
                            .editTrackerLog(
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
    _openCrashFixIfAny(st);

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
    final grouped = <String, List<List<TrackerLogEntry>>>{};
    for (final ses in sorted) {
      final k = StudyDateUtils.formatYmdWeekFromEpochMs(ses.first.startMs);
      grouped.putIfAbsent(k, () => []).add(ses);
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
                  '${StudyDateUtils.formatDurationSeconds(entry.value.expand((ses) => ses).where((r) => r.endMs != null && !r.isExam).fold<double>(0, (a, r) => a + r.durationSeconds))} 공부',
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
              ),
          ],
        ],
      ],
    );
  }

  Widget _buildNodeSummaryList(AppColors c, AppState st) {
    final map = <String, ({Color color, double studySec, double examSec})>{};
    for (final r in st.trackerLogs.where((x) => x.endMs != null)) {
      final key = st.nodePath(r.nodeId);
      final col = nodeDotColor(st, r.nodeId) ?? c.faint;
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

    // 가운데 팝업: 폭 최대 560, 높이 화면의 90%까지. 내용만 스크롤하고
    // 버튼은 오른쪽 아래에 떠 있게 고정(마지막 줄이 가리지 않게 아래 여백).
    final maxH = MediaQuery.sizeOf(context).height * 0.9;
    return Container(
      color: Colors.black.withValues(alpha: 0.42),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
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
                              onPressed: !hasAnyTarget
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
                                  icon:
                                      (st.activeRun == null ||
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
    final (rf, rb, _) = timerSvc.resolveFocusBreak(
      nodeId: st.trackerTarget?.nodeId,
      tree: st.tree,
      lanes: st.lanes,
      areaTimers: st.areaTimers,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );
    final fMin = st.activeRun?.focusMin ?? rf;
    final bMin = st.activeRun?.breakMin ?? rb;
    final isStopwatch = st.activeRun?.kind == TimerKind.stopwatch;
    final computed = timerSvc.computeView(
      kind: isStopwatch ? TimerKind.stopwatch : TimerKind.pomo,
      pomoMode: st.pomoMode,
      run: st.activeRun,
      nowMs: st.nowEpochMs,
      effectiveFocusMin: fMin,
      effectiveBreakMin: bMin,
    );
    // 전체 화면 덮개는 창 전체가 본문이다. 창의 짧은 변에 맞추고 300~440 사이(좁으면 더 작게).
    final scr = context.screenSize;
    final base = context.windowSize.isCompact ? 300.0 : 440.0;
    final sz = math
        .min(base, math.min(scr.width - 48, scr.height - 260))
        .clamp(160.0, base);
    if (!isStopwatch && st.pomoView == .dial) {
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
