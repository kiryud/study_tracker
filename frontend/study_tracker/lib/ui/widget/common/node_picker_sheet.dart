import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/domain_models.dart';
import '../../../models/seed_data.dart';
import 'allow_wrap.dart';

/// 트래커·플래너 공용 고르기 트리 시트
/// ver.1.0.1: 고르기와 새 노드 만들기만 허용하며 기존 구조는 바꾸지 않음
Future<TrackerTarget?> showNodePickerSheet(
  BuildContext context, {
  String title = '측정 대상 고르기',
  bool allowParentArea = true,
  bool allowPlanLink = true,
  String? restrictToParentArea,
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
      allowParentArea: allowParentArea,
      allowPlanLink: allowPlanLink,
      restrictToParentArea: restrictToParentArea,
    ),
  );
}

class _NodePickerSheetBody extends ConsumerStatefulWidget {
  const _NodePickerSheetBody({
    required this.title,
    required this.allowParentArea,
    required this.allowPlanLink,
    this.restrictToParentArea,
  });

  final String title;
  final bool allowParentArea;
  final bool allowPlanLink;
  final String? restrictToParentArea;

  @override
  ConsumerState<_NodePickerSheetBody> createState() =>
      _NodePickerSheetBodyState();
}

class _NodePickerSheetBodyState extends ConsumerState<_NodePickerSheetBody> {
  String? _expandedArea;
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
    final visibleLanes = st.lanes.where((l) {
      if (l.isHidden) return false;
      if (widget.restrictToParentArea != null) {
        return l.area == widget.restrictToParentArea;
      }
      return true;
    }).toList();

    final areaGroups = <String, List<LaneTarget>>{};
    for (final l in visibleLanes) {
      areaGroups.putIfAbsent(l.area, () => []).add(l);
    }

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
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 4),
              AllowWrap(child: Text(
                '영역 경로를 고르고, 원하면 계획을 연결해요. 계획 없이 영역만 골라도 돼요.',
                style: TextStyle(fontSize: 13, color: c.mute),
              )),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: _creatingNew
                      ? _buildNewNodeForm(c)
                      : (_chosenLaneId == null
                            ? _buildAreaTree(c, areaGroups)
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

  Widget _buildAreaTree(
    AppColors c,
    Map<String, List<LaneTarget>> areaGroups,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (final entry in areaGroups.entries) ...[
                InkWell(
                  onTap: () => setState(() {
                    _expandedArea = _expandedArea == entry.key ? null : entry.key;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _expandedArea == entry.key
                              ? LucideIcons.chevronDown
                              : LucideIcons.chevronRight,
                          size: 18,
                          color: c.mute,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: AppColors.areaColor(entry.key),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.key,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        if (widget.allowParentArea)
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(
                              TrackerTarget(area: entry.key),
                            ),
                            child: const Text('이 영역으로'),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_expandedArea == entry.key)
                  for (final lane in entry.value)
                    Container(
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.line)),
                      ),
                      padding: const EdgeInsets.fromLTRB(36, 6, 12, 6),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: AppColors.parseHex(lane.colorHex),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              lane.parts.skip(1).join(' › '),
                              style: TextStyle(fontSize: 14, color: c.ink),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              if (!widget.allowPlanLink) {
                                Navigator.of(context).pop(
                                  TrackerTarget(laneId: lane.id),
                                );
                              } else {
                                setState(() => _chosenLaneId = lane.id);
                              }
                            },
                            child: const Text('고르기'),
                          ),
                        ],
                      ),
                    ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => setState(() => _creatingNew = true),
          icon: const Icon(LucideIcons.plus, size: 18),
          label: const Text('새 영역·대상 만들기'),
        ),
      ],
    );
  }

  Widget _buildPlanStep(AppColors c, dynamic st) {
    final lane = st.laneById(_chosenLaneId) as LaneTarget?;
    if (lane == null) return const SizedBox.shrink();
    final candidateBars = (st.bars as List<PlanBar>)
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
                TrackerTarget(laneId: lane.id, barId: bar.id),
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
                TrackerTarget(laneId: lane.id, todayTitle: todayTask),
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
            TrackerTarget(laneId: lane.id),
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
                  _expandedArea = _areaCtrl.text.trim();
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
