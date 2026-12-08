import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'views/node_period_card.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../feature/timer/provider/timer_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/goal_graph.dart';
import '../../../models/domain_models.dart';
import '../../../models/node_tree.dart';
import '../../../models/inbox.dart';
import '../../widget/common/node_picker_sheet.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/check_resolve_dialog.dart';
import '../../widget/common/node_color.dart';

/// 플래너 서브: 영역 관리 (목표 그래프 + 구조 편집 + 노드 상세 + 노드별 타이머 상속 설정)
class AreaManagementView extends ConsumerStatefulWidget {
  const AreaManagementView({super.key});

  @override
  ConsumerState<AreaManagementView> createState() => _AreaManagementViewState();
}

class _AreaManagementViewState extends ConsumerState<AreaManagementView> {
  String _mode = 'graph'; // 'graph' | 'tree'
  String? _zoomedNodeId;
  String? _selectedNodeOrGateId;
  final _explainCtrl = TextEditingController();

  @override
  void dispose() {
    _explainCtrl.dispose();
    super.dispose();
  }

  /// 그래프 맨 위 이름: 1층 노드 경로의 첫 칸(영역)
  String _graphRootName(AppState st) {
    final n = st.goalNodes.values.where((n) => n.layer == 1).firstOrNull;
    return n?.path.split(' › ').first ?? '';
  }

  /// 확대한 노드까지 경로(영역 다음부터): '› 수학 › 개념 학습' 꼴
  String _zoomCrumb(AppState st) {
    final n = st.goalNodes[_zoomedNodeId];
    if (n == null) return '';
    final parts = [...n.path.split(' › ').skip(1), n.title];
    return parts.map((p) => '› $p').join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final isPhone = context.bodyWindowSize.isCompact;

    if (isPhone && _selectedNodeOrGateId != null && _mode == 'graph') {
      return _buildNodeDetailPanel(c, st, isPhone: true);
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                // 보기 전환 + 경로는 한 줄. 좁으면 경로 글자가 말줄임.
                child: LayoutBuilder(
                  builder: (context, cons) => Row(
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: cons.maxWidth * 0.6,
                        ),
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: const [
                            ButtonSegment(
                              value: 'graph',
                              label: Text(
                                '목표 그래프',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ButtonSegment(
                              value: 'tree',
                              label: Text(
                                '구조 편집',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          selected: {_mode},
                          onSelectionChanged: (s) => setState(() {
                            _mode = s.first;
                            _selectedNodeOrGateId = null;
                          }),
                        ),
                      ),
                      if (_mode == 'graph') ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: TextButton(
                                  onPressed: () => setState(() {
                                    _zoomedNodeId = null;
                                    _selectedNodeOrGateId = null;
                                  }),
                                  child: Text(
                                    _graphRootName(st),
                                    key: const ValueKey('goal_crumb_root'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  _zoomedNodeId != null
                                      ? '${_zoomCrumb(st)} (2층 해야 할 일)'
                                      : '› 1층 학습 대상',
                                  key: const ValueKey('goal_crumb_rest'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: c.mute),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _mode == 'graph'
                    ? _buildGoalGraphCanvas(c, st)
                    : _buildStructureEditor(c, st),
              ),
            ],
          ),
        ),
        if (!isPhone && _mode == 'graph')
          SizedBox(
            // 본문 폭의 40%, 260~330
            width: (context.bodyWidth * 0.4).clamp(260.0, 330.0),
            child: _buildNodeDetailPanel(c, st, isPhone: false),
          ),
      ],
    );
  }

  Widget _buildGoalGraphCanvas(AppColors c, AppState st) {
    final layer = _zoomedNodeId != null ? 2 : 1;
    final nodes = st.goalNodes.values.where((n) => n.layer == layer).toList();
    final gates = st.goalGates.values.where((g) => g.layer == layer).toList();
    final edges = st.goalEdges.where((e) => e.layer == layer).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              width: 780,
              height: 520,
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _GoalGraphEdgesPainter(
                        edges: edges,
                        nodes: st.goalNodes,
                        gates: st.goalGates,
                        inkColor: c.ink,
                        muteColor: c.mute,
                      ),
                    ),
                  ),
                  for (final g in gates)
                    Positioned(
                      left: g.x / 100 * 780 - 65,
                      top: g.y / 100 * 520 - 22,
                      width: 130,
                      child: Builder(
                        builder: (_) {
                          final cnt = gateFulfilledCount(st, g);
                          final ok = cnt >= g.requiredCount;
                          return InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () =>
                                setState(() => _selectedNodeOrGateId = g.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: ok
                                    ? c.ok.withValues(alpha: 0.14)
                                    : c.surf2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _selectedNodeOrGateId == g.id
                                      ? c.ink
                                      : (ok ? c.ok : c.line),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '${g.sources.length}개 중 ${g.requiredCount}개',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${g.label} · $cnt/${g.requiredCount}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: c.mute,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  for (final n in nodes)
                    Positioned(
                      left: n.x / 100 * 780 - 75,
                      top: n.y / 100 * 520 - 40,
                      width: 150,
                      child: Builder(
                        builder: (_) {
                          final locked = isGoalNodeLocked(st, n.id, layer);
                          final pr = n.total > 0
                              ? (n.done / n.total).clamp(0.0, 1.0)
                              : 0.0;
                          return Opacity(
                            opacity: (locked || n.isExternal) ? 0.6 : 1.0,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () =>
                                  setState(() => _selectedNodeOrGateId = n.id),
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: c.bg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _selectedNodeOrGateId == n.id
                                        ? c.ink
                                        : (n.completed ? c.ok : c.line),
                                    width: _selectedNodeOrGateId == n.id
                                        ? 2
                                        : 1.5,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      n.path,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: c.faint,
                                      ),
                                    ),
                                    Text(
                                      '${n.completed ? '✓ ' : ''}${n.title}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: c.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(2),
                                      child: LinearProgressIndicator(
                                        minHeight: 4,
                                        value: pr,
                                        backgroundColor: c.surf2,
                                        color: n.completed ? c.ok : c.pri,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${n.done}/${n.total}${n.unit}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: c.mute,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          locked
                                              ? '선행 미충족'
                                              : '${(pr * 100).round()}%',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: c.mute,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                    if (n.zoom)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: GestureDetector(
                                          onTap: () => setState(() {
                                            _zoomedNodeId = n.id;
                                            _selectedNodeOrGateId = null;
                                          }),
                                          child: Text(
                                            '2층 해야 할 일 보기 →',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: c.priText,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          AllowWrap(
            child: Text(
              '실선 화살표: 시퀀스(선행 조건) · 점선: 다대다 연결 · 노드의 완료 표시는 상세 창에서 수동으로 해요.',
              style: TextStyle(fontSize: 12, color: c.mute),
            ),
          ),
        ],
      ),
    );
  }

  /// 구조 편집 + 영역 드래그 우선순위 + 노드별 타이머 집중·휴식 시간 상속 설정
  Widget _buildStructureEditor(AppColors c, AppState st) {
    final notifier = ref.read(appStateProvider.notifier);
    final timerSvc = ref.watch(timerServiceProvider);
    final curPeriod = st.priorityAtDay(st.todayIndex);
    // 트리 루트 전부(새로 만든 영역 포함), 그날 우선순위 순서
    final roots = st.areaRootsAt(st.todayIndex);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 56),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                curPeriod == null
                    ? '기간별 영역 우선순위'
                    : '기간별 영역 우선순위 (${curPeriod.name})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => showNodePickerSheet(
                context,
                title: '새 영역·대상 추가',
                allowPlanLink: false,
              ),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text(
                '새 노드',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        AllowWrap(
          child: Text(
            '영역은 드래그한 순서가 곧 우선순위예요. 각 노드마다 포모도로 집중·휴식 시간을 상속하거나 직접 지정할 수 있어요.',
            style: TextStyle(fontSize: 12.5, color: c.mute),
          ),
        ),
        const SizedBox(height: 10),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: roots.length,
          onReorder: notifier.reorderAreaPriorityInCurrentPeriod,
          itemBuilder: (ctx, idx) {
            final root = roots[idx];
            final areaName = root.name;
            final areaTimer = root.timer;
            // 영역 아래 모든 노드(중간 노드 포함, 트리 순서)
            final below = <TreeNode>[];
            void walk(String pid) {
              for (final k in st.tree.kidsOf(pid)) {
                below.add(k);
                walk(k.id);
              }
            }

            walk(root.id);

            return Container(
              key: ValueKey('area_${root.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: c.surf,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(13),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.gripVertical, size: 18, color: c.mute),
                        const SizedBox(width: 8),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: areaColorOf(st, areaName),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            areaName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '우선순위 ${idx + 1}',
                          maxLines: 1,
                          style: TextStyle(fontSize: 12, color: c.mute),
                        ),
                        const Spacer(),
                        Flexible(
                          child: TextButton(
                            onPressed: () => _openTimerOverrideDialog(
                              context,
                              title: '$areaName 영역 타이머 기본값',
                              initialFocus:
                                  areaTimer?.focusMin ?? st.defaultFocusMin,
                              initialBreak:
                                  areaTimer?.breakMin ?? st.defaultBreakMin,
                              isOverridden: areaTimer != null,
                              resetLabel: '전체 설정 기본값 따르기',
                              onSave: (f, b) => notifier.setNodeTimer(
                                nodeId: root.id,
                                focusMin: f,
                                breakMin: b,
                              ),
                              onReset: () => notifier.resetNodeTimer(root.id),
                            ),
                            child: Text(
                              areaTimer != null
                                  ? '${areaTimer.focusMin}/${areaTimer.breakMin}분 (직접)'
                                  : '타이머 기본값 상속',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final node in below)
                    Builder(
                      builder: (_) {
                        final (effF, effB, src) = timerSvc.resolveFocusBreak(
                          nodeId: node.id,
                          tree: st.tree,
                          defaultFocusMin: st.defaultFocusMin,
                          defaultBreakMin: st.defaultBreakMin,
                        );
                        final own = node.timer != null;
                        return Container(
                          key: ValueKey('timer_row_${node.id}'),
                          padding: const EdgeInsets.fromLTRB(34, 6, 12, 6),
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: c.line)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  st.tree.pathOf(node.id, from: root.id),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: TextButton(
                                  onPressed: () => _openTimerOverrideDialog(
                                    context,
                                    title: '${st.tree.pathOf(node.id)} 타이머 시간',
                                    initialFocus: effF,
                                    initialBreak: effB,
                                    isOverridden: own,
                                    resetLabel: '부모 값 따르기',
                                    onSave: (f, b) => notifier.setNodeTimer(
                                      nodeId: node.id,
                                      focusMin: f,
                                      breakMin: b,
                                    ),
                                    onReset: () =>
                                        notifier.resetNodeTimer(node.id),
                                  ),
                                  child: Text(
                                    '$effF/$effB분 · ${own ? '직접 고침' : src}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: own ? c.priText : c.mute,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _openTimerOverrideDialog(
    BuildContext context, {
    required String title,
    required int initialFocus,
    required int initialBreak,
    required bool isOverridden,
    required String resetLabel,
    required void Function(int focus, int brk) onSave,
    required VoidCallback onReset,
  }) async {
    int f = initialFocus;
    int b = initialBreak;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            title,
            style: const TextStyle(fontSize: 17),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '집중 시간',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            setLocal(() => f = (f - 5).clamp(5, 180)),
                        icon: const Icon(LucideIcons.minus, size: 16),
                      ),
                      Text('$f분', maxLines: 1, overflow: TextOverflow.ellipsis),
                      IconButton(
                        onPressed: () =>
                            setLocal(() => f = (f + 5).clamp(5, 180)),
                        icon: const Icon(LucideIcons.plus, size: 16),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '휴식 시간',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            setLocal(() => b = (b - 1).clamp(1, 60)),
                        icon: const Icon(LucideIcons.minus, size: 16),
                      ),
                      Text('$b분', maxLines: 1, overflow: TextOverflow.ellipsis),
                      IconButton(
                        onPressed: () =>
                            setLocal(() => b = (b + 1).clamp(1, 60)),
                        icon: const Icon(LucideIcons.plus, size: 16),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              AllowWrap(
                child: Text(
                  '휴식 없이 한 바퀴 시간: ${f + b}분 (집중 + 휴식 합산)',
                  style: TextStyle(fontSize: 12, color: ctx.colors.mute),
                ),
              ),
            ],
          ),
          actions: [
            if (isOverridden)
              TextButton(
                onPressed: () {
                  onReset();
                  Navigator.of(ctx).pop();
                },
                child: Text(
                  resetLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                '취소',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            FilledButton(
              onPressed: () {
                onSave(f, b);
                Navigator.of(ctx).pop();
              },
              child: const Text(
                '저장',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNodeDetailPanel(
    AppColors c,
    AppState st, {
    required bool isPhone,
  }) {
    final notifier = ref.read(appStateProvider.notifier);
    final id = _selectedNodeOrGateId;

    return Container(
      decoration: BoxDecoration(
        color: c.surf,
        border: isPhone ? null : Border(left: BorderSide(color: c.line)),
      ),
      child: id == null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: AllowWrap(
                child: Text(
                  '노드나 "n개 중 k개" 문을 누르면 상세가 열려요. 완료 표시는 노드 상세에서만 할 수 있어요.',
                  style: TextStyle(fontSize: 13.5, color: c.mute, height: 1.5),
                ),
              ),
            )
          : st.goalGates.containsKey(id)
          ? _buildGateDetail(c, st, st.goalGates[id]!, isPhone)
          : _buildGoalNodeDetail(c, st, st.goalNodes[id]!, notifier, isPhone),
    );
  }

  Widget _buildGateDetail(
    AppColors c,
    AppState st,
    SequenceGate g,
    bool isPhone,
  ) {
    final cnt = gateFulfilledCount(st, g);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 56),
      children: [
        if (isPhone)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _selectedNodeOrGateId = null),
              icon: const Icon(LucideIcons.chevronLeft, size: 16),
              label: const Text(
                '그래프로 돌아가기',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        Text(
          '선행 조건',
          style: TextStyle(fontSize: 12, color: c.mute),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          g.label,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.line),
          ),
          child: AllowWrap(
            child: Text(
              '${g.sources.length}개 중 ${g.requiredCount}개가 끝나야 다음으로 갈 수 있어요. 지금 $cnt개 충족.',
              style: TextStyle(fontSize: 13.5, color: c.ink),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalNodeDetail(
    AppColors c,
    AppState st,
    GoalNode node,
    AppStateNotifier notifier,
    bool isPhone,
  ) {
    final full = node.isProgressFull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 56),
      children: [
        if (isPhone)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _selectedNodeOrGateId = null),
              icon: const Icon(LucideIcons.chevronLeft, size: 16),
              label: const Text(
                '그래프로 돌아가기',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        Text(
          '${node.layer}층 · ${node.path}',
          style: TextStyle(fontSize: 12, color: c.mute),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          node.title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // 1층 칸이면 대응 트리 노드의 기간 (목업 x.L===1 → PeriodBox)
        if (node.nodeIdInTree case final treeId?
            when st.tree.contains(treeId)) ...[
          const SizedBox(height: 14),
          NodePeriodCard(nodeId: treeId),
        ],
        const SizedBox(height: 14),
        Text(
          '진도',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.line),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      '${node.done} / ${node.total}${node.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: (full || node.isExternal)
                        ? null
                        : () => notifier.incrementGoalNodeProgress(node.id),
                    child: Text(
                      '+1${node.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: node.total > 0
                    ? (node.done / node.total).clamp(0.0, 1.0)
                    : 0,
                backgroundColor: c.surf2,
                color: node.completed ? c.ok : c.pri,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.line),
          ),
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: node.completed,
            onChanged: full
                ? (_) {
                    notifier.toggleGoalNodeCompleted(node.id);
                    context.showAppSnackBar(
                      node.completed
                          ? '완료 표시를 풀었어요.'
                          : '완료로 표시했어요. 연결된 문의 충족 수가 바뀌었어요.',
                    );
                  }
                : null,
            title: const Text(
              '완료로 표시',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              full
                  ? '진도가 끝까지 갔어요. 끝났는지는 직접 정해요.'
                  : '진도가 끝까지 가야 표시할 수 있어요 (${node.total - node.done}${node.unit} 남음).',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: c.mute),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '목표',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        if (node.goals.isEmpty)
          Text(
            '아직 목표가 없어요.',
            style: TextStyle(fontSize: 13, color: c.mute),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        else
          for (final g in node.goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              // 사용자가 쓴 목표라 줄바꿈 허용
              child: AllowWrap(
                child: Text(
                  '• $g',
                  style: TextStyle(fontSize: 13, color: c.ink),
                ),
              ),
            ),
        const SizedBox(height: 16),
        Text(
          'explain (제2의 뇌)',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        for (final note in node.notes)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.only(left: 10, top: 3, bottom: 3),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.line, width: 3)),
            ),
            // 사용자가 쓴 explain이라 줄바꿈 허용
            child: AllowWrap(
              child: Text(note, style: TextStyle(fontSize: 13, color: c.ink)),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _explainCtrl,
                decoration: const InputDecoration(
                  hintText: '공부법, 자주 틀리는 곳, 걸린 시간',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 6),
            OutlinedButton(
              onPressed: () {
                if (_explainCtrl.text.trim().isEmpty) return;
                notifier.addGoalNodeExplain(node.id, _explainCtrl.text);
                _explainCtrl.clear();
              },
              child: const Text(
                '추가',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (node.zoom) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => setState(() {
              _zoomedNodeId = node.id;
              _selectedNodeOrGateId = null;
            }),
            child: const Text(
              '2층 해야 할 일 보기',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}

class _GoalGraphEdgesPainter extends CustomPainter {
  const _GoalGraphEdgesPainter({
    required this.edges,
    required this.nodes,
    required this.gates,
    required this.inkColor,
    required this.muteColor,
  });

  final List<GoalEdge> edges;
  final Map<String, GoalNode> nodes;
  final Map<String, SequenceGate> gates;
  final Color inkColor;
  final Color muteColor;

  Offset? _posOf(String id, Size size) {
    final n = nodes[id];
    if (n != null) {
      return Offset(n.x / 100 * size.width, n.y / 100 * size.height);
    }
    final g = gates[id];
    if (g != null) {
      return Offset(g.x / 100 * size.width, g.y / 100 * size.height);
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = inkColor
      ..strokeWidth = 1.6;
    final relPaint = Paint()
      ..color = muteColor
      ..strokeWidth = 1.5;
    for (final e in edges) {
      final a = _posOf(e.from, size);
      final b = _posOf(e.to, size);
      if (a == null || b == null) continue;
      if (e.isSequence) {
        canvas.drawLine(
          Offset(a.dx, a.dy + 26),
          Offset(b.dx, b.dy - 24),
          paint,
        );
      } else {
        canvas.drawLine(
          Offset(a.dx, a.dy + 34),
          Offset(b.dx, b.dy - 34),
          relPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GoalGraphEdgesPainter oldDelegate) =>
      oldDelegate.edges != edges ||
      oldDelegate.nodes != nodes ||
      oldDelegate.gates != gates;
}

/// 플래너 서브: 기간 템플릿 뷰
class PeriodTemplatesView extends ConsumerWidget {
  const PeriodTemplatesView({super.key, required this.onAddTemplate});

  final VoidCallback onAddTemplate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 88),
          children: [
            for (final t in st.templates)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.periodText,
                      style: TextStyle(fontSize: 13, color: c.mute),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (int k = 0; k < 7; k++) ...[
                          if (k > 0) const SizedBox(width: 4),
                          Expanded(
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 54),
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: c.surf,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    StudyDateUtils.weekdaysKo[k],
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (k < t.days.length && t.days[k].isNotEmpty)
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.parseHex(
                                          t.colorHex,
                                        ).withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Text(
                                        t.days[k],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          color: c.ink,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (t.warning.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        t.warning,
                        style: TextStyle(fontSize: 12.5, color: c.amber),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 6),
            AllowWrap(
              child: Text(
                '템플릿은 초깃값이라 미래에만 적용돼요. 그 주만 바꾸기와 직접 세운 계획은 템플릿을 고쳐도 남아요.',
                style: TextStyle(fontSize: 12.5, color: c.mute),
              ),
            ),
          ],
        ),
        Positioned(
          right: 18,
          bottom: 56,
          child: FloatingActionButton.extended(
            onPressed: onAddTemplate,
            backgroundColor: c.priC,
            foregroundColor: c.priText,
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text(
              '템플릿 추가',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}

/// ver.1.0.1 신규 서브 페이지: 특이사항 목록 (∞ 보기 벨 아이콘에서 진입)
class SpecialListPage extends ConsumerWidget {
  const SpecialListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    final openChecks = st.openChecksSorted;
    final sortedReasons = [...st.reasons]
      ..sort((a, b) => b.startDay.compareTo(a.startDay));

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text('특이사항', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
            children: [
              Text(
                '처리할 것 ${openChecks.length}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.priText,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              if (openChecks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '처리할 것이 없어요.',
                    style: TextStyle(fontSize: 13.5, color: c.mute),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              else
                for (final ck in openChecks)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: ck.status == .needReason ? c.need : c.amber,
                          width: 2,
                        ),
                      ),
                    ),
                    title: Text(
                      ck.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${StudyDateUtils.formatMonthDayWeek(ck.day)} · ${st.laneById(ck.laneId)?.shortLabel ?? ''} · ${ck.status.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    // 플래너·알림함과 같은 처리: 확인 필요는 창, 못 했음·사유 필요는 사유 입력
                    onTap: () => resolveCheckOutsidePlanner(context, ref, ck),
                  ),
              const SizedBox(height: 20),
              Text(
                '특이사항 ${sortedReasons.length}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.priText,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              if (sortedReasons.isEmpty)
                Text(
                  '남긴 특이사항이 없어요.',
                  style: TextStyle(fontSize: 13.5, color: c.mute),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              else
                for (final r in sortedReasons)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      r.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${StudyDateUtils.formatMonthDayWeek(r.startDay)}${r.endDay > r.startDay ? ' ~ ${StudyDateUtils.formatMonthDayWeek(r.endDay)}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () {
                      notifier.navigateTo(
                        mainTab: .planner,
                        plannerSub: .calendar,
                        jumpDay: r.startDay,
                      );
                      context.pop();
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
