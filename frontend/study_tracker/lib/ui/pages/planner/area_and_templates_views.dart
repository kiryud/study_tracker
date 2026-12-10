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
import '../../widget/common/app_date_time_picker.dart';
import '../../widget/common/app_number_field.dart';
import '../../widget/common/node_picker_sheet.dart';
import '../../widget/common/action_sheet.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/check_resolve_dialog.dart';
import '../../widget/common/node_color.dart';
import '../../widget/common/node_lifecycle_actions.dart';
import 'views/tree_row.dart';
import '../../widget/common/app_text_controller.dart';
import 'calendar_marks_editor.dart';
import '../../../app/theme/selection_style.dart';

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

  /// 구조 편집에서 이름을 눌러 연 노드 상세(트리 노드 id)
  String? _treeDetailId;
  final _explainCtrl = AppTextEditingController();

  /// 구조 편집에서 이름을 적고 있는 새 노드 자리(issues_1208 O-5):
  /// [_addingUnder] 아래 하위, [_addingArea]면 새 영역
  String? _addingUnder;
  bool _addingArea = false;
  final _addCtrl = AppTextEditingController();

  final _addFocus = FocusNode();
  final _treeScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // 영역이 하나도 없으면 만들 수 있는 구조 편집을 먼저 연다
    if (ref.read(appStateProvider).tree.roots.isEmpty) _mode = 'tree';
  }

  @override
  void dispose() {
    _treeScroll.dispose();
    _explainCtrl.dispose();
    _addCtrl.dispose();
    _addFocus.dispose();
    super.dispose();
  }

  /// 확대한 노드까지 경로(영역 다음부터): '› 수학 › 개념 학습' 꼴
  String _zoomCrumb(AppState st) {
    final n = st.goalNodes[_zoomedNodeId];
    if (n == null) return '';
    final parts = [...n.path.split(' › ').skip(1), n.title];
    return parts.map((p) => '› $p').join(' ');
  }

  /// 대시보드 '내 영역' 위젯에서 온 요청: 그 영역 그래프를 보이거나
  /// 구조 편집의 새 영역 칸을 연다(issues_1208 S-3).
  void _takeRequest() {
    if (!mounted) return;
    final notifier = ref.read(appStateProvider.notifier);
    final req = ref.read(appStateProvider).plannerRequest;
    switch (req) {
      case AreaFocusRequest():
        notifier.clearPlannerRequest();
        setState(() {
          _mode = 'graph';
          _zoomedNodeId = null;
          _selectedNodeOrGateId = null;
        });
      case AreaAddRequest():
        notifier.clearPlannerRequest();
        setState(() {
          _mode = 'tree';
          _selectedNodeOrGateId = null;
        });
        _startAdd(null);
        _revealAddRow();
      case PlanInputRequest() || null:
        break;
    }
  }

  /// 새 영역 칸은 구조 편집 맨 끝이라 목록 끝까지 내려 그 칸을 만들고 적게
  /// 한다(목록은 보이는 줄만 만든다).
  Future<void> _revealAddRow() async {
    for (var i = 0; i < 5 && mounted; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!_treeScroll.hasClients) continue;
      final p = _treeScroll.position;
      if (p.pixels >= p.maxScrollExtent) break;
      _treeScroll.jumpTo(p.maxScrollExtent);
    }
    if (mounted) _addFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    if (st.plannerRequest case AreaFocusRequest() || AreaAddRequest()) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _takeRequest());
    }

    // 노드 상세는 모든 크기에서 본문 자리에 열고 '그래프로 돌아가기'로 닫는다
    // (오른쪽에 늘 붙어 있던 상세 영역은 issues_1208 C로 삭제).
    if (_selectedNodeOrGateId != null && _mode == 'graph') {
      return _buildNodeDetailPanel(c, st);
    }
    if (st.tree.nodeOf(_treeDetailId) case final n? when _mode == 'tree') {
      return ColoredBox(color: c.surf, child: _buildTreeNodeDetail(c, st, n));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          // 보기 전환 + 경로는 한 줄. 좁으면 경로 글자가 말줄임.
          child: LayoutBuilder(
            builder: (context, cons) => Row(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: cons.maxWidth * 0.6),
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
                      _treeDetailId = null;
                    }),
                  ),
                ),
                if (_mode == 'graph' && goalGraphArea(st) != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: [
                        // 아래 그래프에 보일 영역 고르기(issues_1208 O-4)
                        Flexible(
                          child: TextButton.icon(
                            key: const ValueKey('goal_area_picker'),
                            onPressed: () => _pickGraphArea(st),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(LucideIcons.chevronDown, size: 16),
                            label: Text(
                              goalGraphArea(st)!.name,
                              key: const ValueKey('goal_crumb_root'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_zoomedNodeId != null)
                          Flexible(
                            child: Text(
                              '${_zoomCrumb(st)} (2층)',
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
    );
  }

  /// 목표 그래프 영역 고르기: 만료되지 않은 영역 목록. 고르면 그 영역의
  /// 1층 그래프로 돌아간다.
  Future<void> _pickGraphArea(AppState st) async {
    final current = goalGraphArea(st)?.id;
    final picked = await showActionSheet<String>(
      context,
      builder: (ctx) => ActionSheet(
        title: '그래프에 보일 영역',
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('닫기', maxLines: 1),
          ),
        ],
        children: [
          for (final r in goalGraphAreas(st))
            // 지금 영역만 프라임 바탕 + 흰 글자(SelectionStyle), 체크 없음
            ListTile(
              key: ValueKey('goal_area_${r.id}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              tileColor: SelectionStyle.background(ctx.colors, r.id == current),
              textColor: SelectionStyle.foreground(
                ctx.colors,
                r.id == current,
                ctx.colors.ink,
              ),
              title: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => Navigator.of(ctx).pop(r.id),
            ),
        ],
      ),
    );
    if (!mounted || picked == null) return;
    ref.read(appStateProvider.notifier).setGoalGraphArea(picked);
    setState(() {
      _zoomedNodeId = null;
      _selectedNodeOrGateId = null;
    });
  }

  Widget _buildGoalGraphCanvas(AppColors c, AppState st) {
    final layer = _zoomedNodeId != null ? 2 : 1;
    final (:nodes, :gates, :edges) = goalGraphVisible(
      st,
      layer,
      goalGraphArea(st)?.id,
    );
    // 목표 그래프가 아직 없는 영역: 하위 노드 목록과 구조 편집으로 가는 버튼
    // (뼈대 설계 '영역 관리의 조작')
    if (nodes.isEmpty && gates.isEmpty && _zoomedNodeId == null) {
      return _buildNoGraphArea(c, st);
    }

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
                          final selected = _selectedNodeOrGateId == n.id;
                          // 선행 미충족은 끊은 선, 다른 1층의 2층은 점선 테두리(목업)
                          final borderStyle = selected
                              ? null
                              : locked
                              ? _GoalBorder.dashed
                              : n.isExternal
                              ? _GoalBorder.dotted
                              : null;
                          return Opacity(
                            opacity: locked
                                ? 0.55
                                : n.isExternal
                                ? 0.6
                                : 1.0,
                            child: CustomPaint(
                              foregroundPainter: borderStyle == null
                                  ? null
                                  : _GoalBorderPainter(
                                      borderStyle,
                                      n.completed ? c.ok : c.mute,
                                    ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(
                                  () => _selectedNodeOrGateId = n.id,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: c.bg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: borderStyle != null
                                        ? null
                                        : Border.all(
                                            color: selected
                                                ? c.ink
                                                : (n.completed ? c.ok : c.line),
                                            width: selected ? 2 : 1.5,
                                          ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          Flexible(
                                            child: Text(
                                              '${n.done}/${n.total}${n.unit}',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: c.mute,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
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
                                          ),
                                        ],
                                      ),
                                      if (n.zoom)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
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
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          _goalLegend(c, st, layer, nodes, edges),
        ],
      ),
    );
  }

  /// 그래프 범례(목업 .gl): 지금 그래프에 있는 것만 보인다. 없으면 줄도 없다.
  Widget _goalLegend(
    AppColors c,
    AppState st,
    int layer,
    List<GoalNode> nodes,
    List<GoalEdge> edges,
  ) {
    final hasSeq = edges.any((e) => e.isSequence);
    final hasRel = edges.any((e) => !e.isSequence);
    final borderKinds = [
      if (nodes.any((n) => isGoalNodeLocked(st, n.id, layer))) '선행 미충족',
      if (nodes.any((n) => n.isExternal)) '다른 1층의 2층',
    ];
    if (!hasSeq && !hasRel && borderKinds.isEmpty) {
      return const SizedBox.shrink();
    }
    final style = TextStyle(fontSize: 12, color: c.mute);
    Widget item(String text, {Widget? sample, Key? key}) => Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (sample != null) ...[sample, const SizedBox(width: 5)],
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
    Widget line(Color color, bool dotted) => CustomPaint(
      size: const Size(22, 2),
      painter: _LegendLinePainter(color, dotted),
    );
    return Padding(
      key: const ValueKey('goal_legend'),
      padding: const EdgeInsets.only(top: 10),
      child: ChipRow(
        spacing: 14,
        children: [
          if (hasSeq)
            item(
              '시퀀스 (선행 조건)',
              key: const ValueKey('goal_legend_seq'),
              sample: line(c.ink, false),
            ),
          if (hasRel)
            item(
              '다대다 연결',
              key: const ValueKey('goal_legend_rel'),
              sample: line(c.mute, true),
            ),
          if (borderKinds.isNotEmpty)
            item(
              '점선 테두리: ${borderKinds.join(' / ')}',
              key: const ValueKey('goal_legend_border'),
            ),
        ],
      ),
    );
  }

  /// 구조 편집 + 영역 드래그 우선순위 + 노드별 타이머 집중·휴식 시간 상속 설정
  Widget _buildStructureEditor(AppColors c, AppState st) {
    final curPeriod = st.priorityAtDay(st.todayIndex);
    // 트리 루트 전부(새로 만든 영역 포함), 그날 우선순위 순서
    final roots = st.areaRootsAt(st.todayIndex);

    return ListView(
      key: const ValueKey('tree_list'),
      controller: _treeScroll,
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
        const SizedBox(height: 10),
        _treeLevel(c, st, null, 0, roots),
        if (_addingArea)
          _addNameRow(c, parentId: null, depth: 0)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('tree_add_area'),
              onPressed: () => _startAdd(null),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text(
                '영역 추가',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }

  /// 새 노드 이름 적기를 그 자리에서 연다. [parentId]가 null이면 새 영역.
  /// 부모가 접혀 있으면 펼쳐서 적는 칸이 하위 맨 끝에 보이게 한다.
  void _startAdd(String? parentId, {int depth = 0}) {
    setState(() {
      _addCtrl.clear();
      _addingArea = parentId == null;
      _addingUnder = parentId;
      if (parentId != null && !_isOpen(parentId, depth)) {
        if (!_flipped.remove(parentId)) _flipped.add(parentId);
      }
    });
    // 칸이 그려진 뒤 바로 적을 수 있게(웹은 autofocus만으로는 못 받는다)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _addFocus.requestFocus();
    });
  }

  void _endAdd() => setState(() {
    _addingArea = false;
    _addingUnder = null;
    _addCtrl.clear();
  });

  void _submitAdd(String? parentId) {
    final name = _addCtrl.text.trim();
    if (name.isNotEmpty) {
      ref
          .read(appStateProvider.notifier)
          .addNode(parentId: parentId, name: name);
    }
    _endAdd();
  }

  /// 그 자리에서 이름을 적는 줄(구조 편집 줄과 같은 들여쓰기)
  Widget _addNameRow(
    AppColors c, {
    required String? parentId,
    required int depth,
  }) {
    return Padding(
      key: ValueKey('tree_add_row_${parentId ?? 'root'}'),
      padding: EdgeInsets.only(
        left: 6 + depth * TreeRow.indent + TreeRow.handleWidth,
        top: 2,
        bottom: 4,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('tree_add_input'),
              controller: _addCtrl,
              focusNode: _addFocus,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitAdd(parentId),
              decoration: InputDecoration(
                isDense: true,
                hintText: parentId == null ? '새 영역 이름' : '새 하위 노드 이름',
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('tree_add_ok'),
            tooltip: '추가',
            onPressed: () => _submitAdd(parentId),
            icon: Icon(LucideIcons.check, size: 18, color: c.pri),
          ),
          IconButton(
            key: const ValueKey('tree_add_cancel'),
            tooltip: '취소',
            onPressed: _endAdd,
            icon: Icon(LucideIcons.x, size: 18, color: c.mute),
          ),
        ],
      ),
    );
  }

  /// 펼침 상태: 영역(깊이 0)은 처음에 펼침, 그 아래는 접힘. 누르면 뒤집는다.
  final Set<String> _flipped = {};
  bool _isOpen(String id, int depth) => (depth == 0) != _flipped.contains(id);

  /// 같은 부모 아래 하위 묶음. 손잡이로 끌면 이 묶음 안에서만 순서가 바뀌고,
  /// 펼친 하위는 부모와 함께 움직인다.
  Widget _treeLevel(
    AppColors c,
    AppState st,
    String? parentId,
    int depth,
    List<TreeNode> kids,
  ) {
    final notifier = ref.read(appStateProvider.notifier);
    final list = ReorderableListView(
      key: ValueKey('tree_level_${parentId ?? 'root'}'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      onReorder: (o, n) => parentId == null
          ? notifier.reorderAreaPriorityInCurrentPeriod(o, n)
          : notifier.reorderTreeKids(parentId, o, n),
      children: [
        for (final (i, k) in kids.indexed)
          Column(
            key: ValueKey('tree_${k.id}'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _treeRow(c, st, k, i, depth),
              // 하위가 모두 숨겨져 있어도 펼치면 숨긴 줄이 보여야 풀 수 있다
              if (st.tree.allKidsOf(k.id).isNotEmpty && _isOpen(k.id, depth))
                _treeLevel(c, st, k.id, depth + 1, st.tree.kidsOf(k.id)),
              if (_addingUnder == k.id)
                _addNameRow(c, parentId: k.id, depth: depth + 1),
            ],
          ),
      ],
    );

    // 숨긴 하위는 순서 묶음 밖 맨 아래에 흐리게 둔다(끌기 없음, 풀기·삭제만).
    final hidden = [
      for (final k in st.tree.allKidsOf(parentId))
        if (k.hidden) k,
    ];
    if (hidden.isEmpty) return list;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        list,
        for (final k in hidden) _hiddenRow(c, st, k, depth),
      ],
    );
  }

  /// 숨긴 노드 줄: 이름과 '숨김', ⋯에는 숨김 풀기와 삭제만
  Widget _hiddenRow(AppColors c, AppState st, TreeNode node, int depth) {
    final notifier = ref.read(appStateProvider.notifier);
    return Container(
      key: ValueKey('tree_hidden_${node.id}'),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: node.isRoot ? c.surf : c.bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TreeRow(
        depth: depth,
        strong: node.isRoot,
        dimmed: true,
        color: nodeDotColor(st, node.id) ?? AppColors.areaFallback,
        title: node.name,
        onTapTitle: () => setState(() => _treeDetailId = node.id),
        meta: '숨김',
        trailing: [
          PopupMenuButton<String>(
            key: ValueKey('tree_more_${node.id}'),
            icon: Icon(LucideIcons.ellipsis, size: 16, color: c.mute),
            padding: EdgeInsets.zero,
            onSelected: (v) => switch (v) {
              'unhide' => notifier.setNodeHidden(node.id, false),
              _ => confirmDeleteNode(context, ref, node),
            },
            itemBuilder: (_) => [
              _menuItem('unhide', '숨김 풀기'),
              _menuItem('delete', '삭제'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _treeRow(
    AppColors c,
    AppState st,
    TreeNode node,
    int index,
    int depth,
  ) {
    final notifier = ref.read(appStateProvider.notifier);
    final timerSvc = ref.watch(timerServiceProvider);
    final kids = st.tree.kidsOf(node.id);
    final isArea = node.isRoot;
    final (effF, effB, src) = timerSvc.resolveFocusBreak(
      nodeId: node.id,
      tree: st.tree,
      defaultFocusMin: st.defaultFocusMin,
      defaultBreakMin: st.defaultBreakMin,
    );
    final own = node.timer != null;
    final timerText = isArea
        ? (own ? '$effF/$effB분 (직접)' : '타이머 기본값 상속')
        : '$effF/$effB분 · ${own ? '직접 고침' : src}';

    return Container(
      key: ValueKey('timer_row_${node.id}'),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: isArea ? c.surf : c.bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TreeRow(
        depth: depth,
        strong: isArea,
        dimmed: node.isExpired,
        color: nodeDotColor(st, node.id) ?? AppColors.areaFallback,
        title: node.name,
        onTapTitle: () => setState(() => _treeDetailId = node.id),
        handle: ReorderableDragStartListener(
          index: index,
          child: TreeRow.grip(context),
        ),
        expanded: st.tree.allKidsOf(node.id).isEmpty
            ? null
            : _isOpen(node.id, depth),
        onToggle: () => setState(() {
          if (!_flipped.remove(node.id)) _flipped.add(node.id);
        }),
        meta: node.isExpired
            ? '만료'
            : isArea
            ? '우선순위 ${index + 1}'
            : (kids.isEmpty ? null : '하위 ${kids.length}'),
        trailing: [
          Flexible(
            flex: 2,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 36),
              ),
              onPressed: () => _openTimerOverrideDialog(
                context,
                title: isArea
                    ? '${node.name} 영역 타이머 기본값'
                    : '${st.tree.pathOf(node.id)} 타이머 시간',
                initialFocus: effF,
                initialBreak: effB,
                isOverridden: own,
                resetLabel: isArea ? '전체 설정 기본값 따르기' : '부모 값 따르기',
                onSave: (f, b) => notifier.setNodeTimer(
                  nodeId: node.id,
                  focusMin: f,
                  breakMin: b,
                ),
                onReset: () => notifier.resetNodeTimer(node.id),
              ),
              child: Text(
                timerText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: own ? c.priText : c.mute,
                ),
              ),
            ),
          ),
          if (!node.isExpired)
            IconButton(
              key: ValueKey('tree_add_${node.id}'),
              tooltip: '하위 추가',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 36),
              onPressed: () => _startAdd(node.id, depth: depth),
              icon: Icon(LucideIcons.plus, size: 16, color: c.mute),
            ),
          PopupMenuButton<String>(
            key: ValueKey('tree_more_${node.id}'),
            icon: Icon(LucideIcons.ellipsis, size: 16, color: c.mute),
            padding: EdgeInsets.zero,
            onSelected: (v) => switch (v) {
              'move' => _moveNode(st, node),
              'hide' => notifier.setNodeHidden(node.id, true),
              'expire' => expireNodeWithMessage(context, ref, node),
              'restore' => restoreNodeWithMessage(context, ref, node),
              _ => confirmDeleteNode(context, ref, node),
            },
            itemBuilder: (_) => [
              if (!isArea && !node.isExpired) _menuItem('move', '옮기기'),
              _menuItem('hide', '숨기기'),
              node.isExpired
                  ? _menuItem('restore', '만료 되돌리기')
                  : _menuItem('expire', '만료'),
              _menuItem('delete', '삭제'),
            ],
          ),
        ],
      ),
    );
  }

  static PopupMenuItem<String> _menuItem(String value, String label) =>
      PopupMenuItem(
        key: ValueKey('tree_menu_$value'),
        value: value,
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      );

  /// ⋯ → 옮기기: 고르기 창에서 새 부모를 고르고, 재분류할지 묻는다
  /// (목업 TreeEdit). 기록은 노드를 가리키므로 지난 기록도 새 경로로 보인다.
  Future<void> _moveNode(AppState st, TreeNode node) async {
    final notifier = ref.read(appStateProvider.notifier);
    final picked = await showNodePickerSheet(
      context,
      title: '${node.name} 옮길 곳',
      verb: '이 아래로 옮기기',
      allowPlanLink: false,
    );
    final to = picked?.nodeId;
    if (to == null || !mounted) return;
    final tree = ref.read(appStateProvider).tree;
    if (to == node.id || tree.isDescendant(to, node.id)) {
      context.showAppSnackBar('자기 자신이나 자기 하위로는 옮길 수 없어요.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${node.name} → ${tree.pathOf(to)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17),
        ),
        content: const AllowWrap(child: Text('지난 기록까지 새 경로로')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              '취소',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              '재분류',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final r = notifier.moveTreeNode(node.id, to);
    context.showAppSnackBar(switch (r) {
      NodeMoved() => '재분류했어요. 지난 기록도 새 경로로 바뀌었어요.',
      NodeMoveBlocked(reason: .outsideParentPeriod) => '옮길 곳의 기간 밖이라 옮길 수 없어요.',
      NodeMoveBlocked(reason: .intoItself) => '자기 자신이나 자기 하위로는 옮길 수 없어요.',
      NodeMoveBlocked() => '옮기지 않았어요.',
    });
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
          // 버튼은 고정, 내용만 스크롤(낮은 창)
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 숫자 입력칸(issues_1208b BE). 범위 밖 값은 저장할 때 되돌린다.
                for (final (label, value, key, set) in [
                  ('집중 시간', f, 'timer_focus', (int v) => f = v),
                  ('휴식 시간', b, 'timer_break', (int v) => b = v),
                ])
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppNumberField(
                        key: ValueKey(key),
                        value: value,
                        unit: '분',
                        onChanged: (v) => setLocal(() => set(v)),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                AllowWrap(
                  child: Text(
                    '휴식 없이 한 바퀴 시간: ${f + b}분',
                    style: TextStyle(fontSize: 12, color: ctx.colors.mute),
                  ),
                ),
              ],
            ),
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

  Widget _buildNoGraphArea(AppColors c, AppState st) {
    final area = goalGraphArea(st);
    final kids = area == null ? const <TreeNode>[] : st.tree.kidsOf(area.id);
    return ListView(
      key: const ValueKey('graph_no_nodes'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 56),
      children: [
        for (final k in kids)
          TreeRow(
            depth: 0,
            dimmed: k.isExpired,
            color: nodeDotColor(st, k.id) ?? AppColors.areaFallback,
            title: k.name,
            onTapTitle: () => setState(() {
              _mode = 'tree';
              _treeDetailId = k.id;
            }),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('graph_to_tree'),
            onPressed: () => setState(() => _mode = 'tree'),
            icon: const Icon(LucideIcons.listTree, size: 16),
            label: const Text(
              '구조 편집에서 노드 만들기',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  /// 트리 노드의 상세: 경로, 기간, 진도·목표, 하위 목록. 데이터가 아직 없는
  /// 노드도 열린다(뼈대 설계 '노드 상세'). 진도·목표는 이 노드에 이어진 목표
  /// 그래프 칸이 있으면 그 값을 보인다.
  Widget _buildTreeNodeDetail(AppColors c, AppState st, TreeNode node) {
    final goal = st.goalNodes.values
        .where((g) => g.nodeIdInTree == node.id)
        .firstOrNull;
    final kids = st.tree.kidsOf(node.id);
    final up = st.tree.pathOf(node.parentId);
    Widget label(String t) => Text(
      t,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.ink),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    Widget blank(String t) => Text(
      t,
      style: TextStyle(fontSize: 13, color: c.mute),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return ListView(
      key: const ValueKey('tree_node_detail'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 56),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _treeDetailId = null),
            icon: const Icon(LucideIcons.chevronLeft, size: 16),
            label: const Text(
              '구조 편집으로 돌아가기',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (up.isNotEmpty)
          Text(
            up,
            style: TextStyle(fontSize: 12, color: c.mute),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: 2),
        Text(
          node.name,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 14),
        NodePeriodCard(nodeId: node.id),
        const SizedBox(height: 18),
        label('진도'),
        const SizedBox(height: 6),
        blank(goal == null ? '—' : '${goal.done} / ${goal.total}${goal.unit}'),
        const SizedBox(height: 18),
        label('목표'),
        const SizedBox(height: 6),
        if (goal == null || goal.goals.isEmpty)
          blank('아직 목표가 없어요.')
        else
          for (final g in goal.goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: AllowWrap(
                child: Text(
                  '• $g',
                  style: TextStyle(fontSize: 13, color: c.ink),
                ),
              ),
            ),
        if (kids.isNotEmpty) ...[
          const SizedBox(height: 18),
          label('하위'),
          const SizedBox(height: 6),
          for (final k in kids)
            TreeRow(
              depth: 0,
              dimmed: k.isExpired,
              color: nodeDotColor(st, k.id) ?? AppColors.areaFallback,
              title: k.name,
              onTapTitle: () => setState(() => _treeDetailId = k.id),
            ),
        ],
      ],
    );
  }

  Widget _buildNodeDetailPanel(AppColors c, AppState st) {
    final notifier = ref.read(appStateProvider.notifier);
    final id = _selectedNodeOrGateId!;
    return ColoredBox(
      color: c.surf,
      child: st.goalGates.containsKey(id)
          ? _buildGateDetail(c, st, st.goalGates[id]!)
          : _buildGoalNodeDetail(c, st, st.goalNodes[id]!, notifier),
    );
  }

  Widget _buildGateDetail(AppColors c, AppState st, SequenceGate g) {
    final cnt = gateFulfilledCount(st, g);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 56),
      children: [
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
  ) {
    final full = node.isProgressFull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 56),
      children: [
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

/// 플래너 서브: 템플릿 뷰(기간 템플릿·날짜 항목·D-day, issues_1208b AT-2)
class PeriodTemplatesView extends ConsumerStatefulWidget {
  const PeriodTemplatesView({
    super.key,
    required this.onAddTemplate,
    required this.onEditTemplate,
  });

  final VoidCallback onAddTemplate;

  /// 템플릿 [id]를 고치는 입력 화면을 연다
  final void Function(String id) onEditTemplate;

  @override
  ConsumerState<PeriodTemplatesView> createState() =>
      _PeriodTemplatesViewState();
}

/// 기간 템플릿 목록: 구조 편집과 같은 줄([TreeRow])에 템플릿마다 한 줄,
/// 펼치면 기간·요일별 한 주·경고가 색 점 자리에 맞춰 들여 나온다.
class _PeriodTemplatesViewState extends ConsumerState<PeriodTemplatesView> {
  final Set<String> _folded = {};

  /// 펼친 내용은 색 점 자리에서 시작(TreeRow 왼쪽 여백 + 손잡이 + 화살표)
  static const double _bodyInset =
      6 + TreeRow.handleWidth + TreeRow.toggleWidth;

  static String _status(PeriodTemplate t, int today) =>
      t.endDay < today ? '끝남' : (t.startDay > today ? '시작 전' : '적용 중');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);

    // 세 구역(기간 템플릿·날짜 항목·D-day)은 같은 꼴: 구역 제목, 항목들,
    // 맨 아래 같은 모양의 추가 버튼.
    return ListView(
      key: const ValueKey('templates_list'),
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _sectionTitle(c, '기간 템플릿'),
        for (final t in st.templates)
          Padding(
            key: ValueKey('tpl_${t.id}'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surf,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TreeRow(
                    depth: 0,
                    strong: true,
                    color: AppColors.parseHex(t.colorHex),
                    title: t.name,
                    meta: _status(t, st.todayIndex),
                    expanded: !_folded.contains(t.id),
                    onToggle: () => setState(() {
                      if (!_folded.remove(t.id)) _folded.add(t.id);
                    }),
                  ),
                ),
                if (!_folded.contains(t.id))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(_bodyInset, 6, 8, 4),
                    child: _templateBody(c, t),
                  ),
                if (!_folded.contains(t.id))
                  Padding(
                    padding: const EdgeInsets.only(left: _bodyInset),
                    child: _templateActions(t, st.todayIndex),
                  ),
              ],
            ),
          ),
        CalendarMarkAddButton(
          key: const ValueKey('tpl_add'),
          label: '기간 템플릿 추가',
          onPressed: widget.onAddTemplate,
        ),
        _sectionTitle(c, '날짜 항목'),
        for (final e in st.dateItems)
          CalendarMarkRow(
            key: ValueKey('item_row_${e.id}'),
            color: AppColors.parseHex(e.colorHex),
            title: e.name,
            detail: dateItemWhenText(e),
            onTap: () => editDateItem(context, ref, existing: e),
          ),
        CalendarMarkAddButton(
          key: const ValueKey('item_add'),
          label: '날짜 항목 추가',
          onPressed: () => editDateItem(context, ref),
        ),
        _sectionTitle(c, 'D-day'),
        for (final d in st.ddays)
          CalendarMarkRow(
            key: ValueKey('dday_row_${d.id}'),
            title: d.name,
            detail: ddayRuleText(d),
            onTap: () => editDDay(context, ref, existing: d),
          ),
        CalendarMarkAddButton(
          key: const ValueKey('dday_add'),
          label: 'D-day 추가',
          onPressed: () => editDDay(context, ref),
        ),
      ],
    );
  }

  /// 템플릿마다 버튼 셋(뼈대 설계 '기간 템플릿 관리'): 캘린더에서 보기는 그
  /// 기간의 월 보기로, 편집은 입력 화면으로, 끝내기는 끝날을 고르고 확인한
  /// 뒤 끝날을 당긴다. 이미 끝난 템플릿에는 끝내기가 없다.
  Widget _templateActions(PeriodTemplate t, int today) {
    Widget btn(String key, String label, VoidCallback onPressed) => TextButton(
      key: ValueKey('tpl_${key}_${t.id}'),
      onPressed: onPressed,
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    return ChipRow(
      spacing: 4,
      children: [
        btn('view', '캘린더에서 보기', () {
          ref.read(appStateProvider.notifier)
            ..setCalendarViewMode(.month)
            ..setCalendarCursorDay(t.startDay)
            ..setPlannerSubTab(.planner);
        }),
        btn('edit', '편집', () => widget.onEditTemplate(t.id)),
        if (t.endDay >= today) btn('end', '끝내기', () => _endTemplate(t, today)),
      ],
    );
  }

  Future<void> _endTemplate(PeriodTemplate t, int today) async {
    final day = await pickAppDate(
      context,
      initialDay: today.clamp(t.startDay, t.endDay),
      title: '끝날 고르기',
    );
    if (day == null || !mounted) return;
    if (day < t.startDay || day >= t.endDay) {
      context.showAppSnackBar('끝날은 템플릿 기간 안에서 지금 끝날보다 앞이어야 해요.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('기간 템플릿 끝내기', maxLines: 1),
        content: AllowWrap(
          child: Text(
            '"${t.name}"을(를) ${StudyDateUtils.formatMonthDay(day)}에 끝낼까요? '
            '그날까지는 그대로 남아요.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소', maxLines: 1),
          ),
          FilledButton(
            key: const ValueKey('tpl_end_ok'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('끝내기', maxLines: 1),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    ref.read(appStateProvider.notifier).endPeriodTemplate(t.id, day);
  }

  /// 구역 제목(기간 템플릿·날짜 항목·D-day)
  Widget _sectionTitle(AppColors c, String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 2),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: c.priText,
      ),
    ),
  );

  /// 펼친 템플릿: 기간 · 요일별 한 주 · 경고
  Widget _templateBody(AppColors c, PeriodTemplate t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.periodText,
          style: TextStyle(fontSize: 13, color: c.mute),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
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
                            style: TextStyle(fontSize: 9.5, color: c.ink),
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
          const SizedBox(height: 8),
          Text(
            t.warning,
            style: TextStyle(fontSize: 12.5, color: c.amber),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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
                        plannerSub: .planner,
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

/// 목표 그래프 노드 테두리 모양(선행 미충족: 끊은 선, 다른 1층의 2층: 점선)
enum _GoalBorder { dashed, dotted }

class _GoalBorderPainter extends CustomPainter {
  _GoalBorderPainter(this.style, this.color);

  final _GoalBorder style;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(w / 2),
          const Radius.circular(12),
        ),
      );
    final (dash, gap) = style == _GoalBorder.dashed ? (6.0, 4.0) : (1.5, 3.0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GoalBorderPainter old) =>
      old.style != style || old.color != color;
}

/// 범례의 선 견본(실선 또는 점선)
class _LegendLinePainter extends CustomPainter {
  _LegendLinePainter(this.color, this.dotted);

  final Color color;
  final bool dotted;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final y = size.height / 2;
    if (!dotted) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 4) {
      canvas.drawLine(Offset(x, y), Offset(x + 2, y), paint);
    }
  }

  @override
  bool shouldRepaint(_LegendLinePainter old) =>
      old.color != color || old.dotted != dotted;
}
