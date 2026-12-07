import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../../models/seed_data.dart';
import 'chip_row.dart';
import 'node_color.dart';

/// 트래커·플래너 공용 고르기 창 (rework_plan 3장 6번 뼈대).
/// 위 줄은 고른 경로 칩, 아래 줄은 하위 칩(하위 개수), 맨 아래는 경로와 확정
/// 버튼. 중간 노드도 고를 수 있다. 고르기와 새 노드 만들기만 하고 기존 구조는
/// 바꾸지 않는다.
/// - [start]: 처음 열 노드(측정 중이면 지금 재는 노드)
/// - [floor]: 이 노드보다 위로는 못 올라감
/// - [verb]: 확정 버튼 문구
/// - [allowPlanLink]가 false면 계획 연결 단계 없이 바로 고른다.
Future<TrackerTarget?> showNodePickerSheet(
  BuildContext context, {
  String title = '측정 대상 고르기',
  String? verb,
  bool allowPlanLink = true,
  String? start,
  String? floor,
}) {
  return showModalBottomSheet<TrackerTarget>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _NodePickerSheetBody(
      title: title,
      verb: verb,
      allowPlanLink: allowPlanLink,
      start: start,
      floor: floor,
    ),
  );
}

class _NodePickerSheetBody extends ConsumerStatefulWidget {
  const _NodePickerSheetBody({
    required this.title,
    required this.verb,
    required this.allowPlanLink,
    required this.start,
    required this.floor,
  });

  final String title;
  final String? verb;
  final bool allowPlanLink;
  final String? start;
  final String? floor;

  @override
  ConsumerState<_NodePickerSheetBody> createState() =>
      _NodePickerSheetBodyState();
}

class _NodePickerSheetBodyState extends ConsumerState<_NodePickerSheetBody> {
  /// 지금 고른 노드(null = 전체)
  late String? _cur = widget.start ?? widget.floor;
  String? _chosenLaneId;
  bool _creatingNew = false;
  final _areaCtrl = TextEditingController();
  final _midCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();

  @override
  void dispose() {
    _areaCtrl.dispose();
    _midCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: context.screenHeight * 0.84),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            12,
            22,
            22 + MediaQuery.viewInsetsOf(context).bottom,
          ),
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
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: _creatingNew
                      ? _buildNewNodeForm(c)
                      : (_chosenLaneId == null
                            ? _buildTreeStep(c, st)
                            : _buildPlanStep(c, st)),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('닫기'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 노드를 확정: 계획 연결 단계가 있으면 그리로, 아니면 바로 돌려준다.
  void _pick(AppState st, String id) {
    if (widget.allowPlanLink && st.laneById(id) != null) {
      final hasBars = st.bars.any(
        (b) =>
            b.laneId == id &&
            b.startDay <= st.todayIndex + 14 &&
            b.endDay >= st.todayIndex - 7,
      );
      if (hasBars || SeedData.todaySuggestedTasks[id] != null) {
        setState(() => _chosenLaneId = id);
        return;
      }
    }
    Navigator.of(context).pop(TrackerTarget(nodeId: id));
  }

  Widget _chip(
    AppColors c, {
    required String label,
    Color? dot,
    bool selected = false,
    int? count,
    required VoidCallback onTap,
    Key? key,
  }) {
    return Material(
      key: key,
      color: c.bg,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? c.sel : c.line, width: selected ? 2 : 1),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: c.ink,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  maxLines: 1,
                  style: TextStyle(fontSize: 11, color: c.mute),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(AppColors c, List<Widget> children, {bool top = false, Key? key}) {
    // 경로 줄은 지금 고른 노드(맨 끝)가 먼저 보이게
    return Container(
      key: key,
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: top ? c.surf : null,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ChipRow(startAtEnd: top, children: children),
      ),
    );
  }

  Widget _buildTreeStep(AppColors c, AppState st) {
    final tree = st.tree;
    final lim = widget.floor;
    final cur = tree.contains(_cur) ? _cur : (tree.contains(lim) ? lim : null);
    final trail = tree.ancestors(cur);
    // floor가 있으면 그 노드부터만 경로에 보인다
    final base = lim == null
        ? 0
        : trail.indexWhere((n) => n.id == lim).clamp(0, trail.length);
    final kids = tree.kidsOf(cur);
    final shownTrail = trail.skip(base).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row(c, key: const ValueKey('picker_trail'), top: true, [
          if (lim == null)
            _chip(
              c,
              label: '전체',
              selected: cur == null,
              onTap: () => setState(() => _cur = null),
            ),
          for (final (k, n) in shownTrail.indexed) ...[
            if (k > 0 || lim == null)
              Text('›', style: TextStyle(color: c.mute)),
            _chip(
              c,
              key: ValueKey('picker_trail_${n.id}'),
              label: n.name,
              dot: nodeDotColor(st, n.id),
              selected: n.id == cur,
              onTap: () => setState(() => _cur = n.id),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        _row(c, key: const ValueKey('picker_kids'), [
          for (final n in kids)
            _chip(
              c,
              key: ValueKey('picker_kid_${n.id}'),
              label: n.name,
              dot: nodeDotColor(st, n.id),
              count: tree.kidsOf(n.id).isEmpty ? null : tree.kidsOf(n.id).length,
              onTap: () => setState(() => _cur = n.id),
            ),
          Tooltip(
            message: cur == null ? '영역 만들기' : '하위 노드 만들기',
            child: _chip(
              c,
              label: '+',
              onTap: () => setState(() {
                final names = [for (final n in trail) n.name];
                _areaCtrl.text = names.isNotEmpty ? names.first : '';
                // 지금 양식은 영역 › 가운데 분류 › 대상 세 칸이라 2층까지만 채운다
                _midCtrl.text = names.length == 2 ? names[1] : '';
                _creatingNew = true;
              }),
            ),
          ),
        ]),
        if (kids.isEmpty && cur != null) ...[
          const SizedBox(height: 8),
          Text(
            '아래 노드가 없어요. 이 노드로 고르거나 + 로 만들어요.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: c.mute),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                cur == null ? '영역을 골라요' : tree.pathOf(cur),
                key: const ValueKey('picker_path'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: c.mute),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: FilledButton(
                onPressed: cur == null ? null : () => _pick(st, cur),
                child: Text(
                  widget.verb ?? '이 노드로 재기',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlanStep(AppColors c, AppState st) {
    final lane = st.laneById(_chosenLaneId);
    if (lane == null) return const SizedBox.shrink();
    final candidateBars = st.bars
        .where(
          (b) =>
              b.laneId == lane.id &&
              b.startDay <= st.todayIndex + 14 &&
              b.endDay >= st.todayIndex - 7,
        )
        .toList();
    final todayTask = SeedData.todaySuggestedTasks[lane.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.parseHex(lane.colorHex),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                lane.path,
                style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _chosenLaneId = null),
              child: const Text('다시 고르기'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '계획 연결 (선택)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: c.mute,
          ),
        ),
        const SizedBox(height: 6),
        for (final bar in candidateBars)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(
                TrackerTarget(nodeId: lane.id, barId: bar.id),
              ),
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
                      bar.title,
                      style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${StudyDateUtils.formatMonthDayWeek(bar.startDay)} ~ ${StudyDateUtils.formatMonthDayWeek(bar.endDay)} · 이번 시기 계획',
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (todayTask != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(
                TrackerTarget(nodeId: lane.id, todayTitle: todayTask),
              ),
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
                      todayTask,
                      style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '오늘 하기로 한 것',
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ],
                ),
              ),
            ),
          ),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).pop(
            TrackerTarget(nodeId: lane.id),
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: c.line),
              color: c.surf,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '계획 연결 없이 시작',
                  style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  '멈출 때 결과 창에서 골라도 돼요',
                  style: TextStyle(fontSize: 12, color: c.mute),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNewNodeForm(AppColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _areaCtrl,
          decoration: const InputDecoration(
            labelText: '영역 (1층 루트, 예: 수능)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _midCtrl,
          decoration: const InputDecoration(
            labelText: '가운데 분류 (선택, 예: 수학)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _targetCtrl,
          decoration: const InputDecoration(
            labelText: '학습 대상 이름 (예: 기출 오답 분석)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '고르기 트리에서는 새 노드 만들기만 되고, 기존 구조 변경은 플래너 > 영역 관리에서 해요.',
          style: TextStyle(fontSize: 12, color: c.mute),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => setState(() => _creatingNew = false),
              child: const Text('취소'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                if (_areaCtrl.text.trim().isEmpty ||
                    _targetCtrl.text.trim().isEmpty) {
                  return;
                }
                ref.read(appStateProvider.notifier).addNewLaneTarget(
                  areaName: _areaCtrl.text,
                  middleGroup: _midCtrl.text,
                  targetName: _targetCtrl.text,
                );
                setState(() {
                  _cur = ref.read(appStateProvider).tree
                      .rootNamed(_areaCtrl.text.trim())
                      ?.id;
                  _creatingNew = false;
                });
              },
              child: const Text('만들기'),
            ),
          ],
        ),
      ],
    );
  }
}
