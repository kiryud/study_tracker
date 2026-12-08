// 플래너 디자인 설정(issues_1208 L-2, L-4 반복 일정·D-day). 여기 설정은 ∞ 보기와 연·월·주·일·간트
// 캘린더에 똑같이 적용된다. 주 시작 요일·하루 시작 시각은 앱 설정과 같은 값.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/node_tree.dart';
import '../../widget/common/app_wheel_picker.dart';
import '../../widget/common/node_color.dart';
import 'calendar_marks_editor.dart';
import 'views/tree_row.dart';

class PlannerDesignPage extends ConsumerStatefulWidget {
  const PlannerDesignPage({super.key});

  @override
  ConsumerState<PlannerDesignPage> createState() => _PlannerDesignPageState();
}

class _PlannerDesignPageState extends ConsumerState<PlannerDesignPage> {
  /// 접은 노드(처음엔 모두 펼침)
  final Set<String> _folded = {};

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final red = st.redDays;

    Widget oneLine(String text) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);

    Widget dropdownRow<T>({
      required Key key,
      required String label,
      required T value,
      required List<(T, String)> items,
      required ValueChanged<T> onChanged,
    }) => Row(
      children: [
        Expanded(child: oneLine(label)),
        const SizedBox(width: 8),
        DropdownButton<T>(
          key: key,
          value: value,
          items: [
            for (final (v, l) in items)
              DropdownMenuItem(value: v, child: oneLine(l)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );

    Widget redSwitch(String key, String label, bool v, ValueChanged<bool> f) =>
        SwitchListTile(
          key: ValueKey('red_$key'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: oneLine(label),
          value: v,
          onChanged: f,
        );

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          '플래너 디자인 설정',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            key: const ValueKey('planner_design_list'),
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _Section(
                title: '주·하루',
                children: [
                  dropdownRow<int>(
                    key: const ValueKey('design_week_start'),
                    label: '주 시작 요일',
                    value: st.weekStartDay,
                    items: [
                      for (final (i, w) in StudyDateUtils.weekdaysKo.indexed)
                        (i, '$w요일'),
                    ],
                    onChanged: (v) =>
                        notifier.updateGeneralPlannerSettings(weekStartDay: v),
                  ),
                  Row(
                    children: [
                      Expanded(child: oneLine('하루 시작 시각')),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: dayStartWheelWidth,
                        height: dayStartWheelHeight,
                        child: AppTimeWheel(
                          key: const ValueKey('design_day_start'),
                          keyPrefix: 'design_day_start',
                          minuteOfDay: StudyDateUtils.parseMinutesOfDay(
                            st.dayStartTime,
                          ),
                          onChanged: (m) =>
                              notifier.updateGeneralPlannerSettings(
                                dayStartTime: StudyDateUtils.formatMinutesOfDay(
                                  m,
                                ),
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _Section(
                title: '빨간 날',
                children: [
                  redSwitch(
                    'sat',
                    '토요일',
                    red.saturday,
                    (v) => notifier.setRedDays(red.copyWith(saturday: v)),
                  ),
                  redSwitch(
                    'sun',
                    '일요일',
                    red.sunday,
                    (v) => notifier.setRedDays(red.copyWith(sunday: v)),
                  ),
                  redSwitch(
                    'holiday',
                    '공휴일',
                    red.holiday,
                    (v) => notifier.setRedDays(red.copyWith(holiday: v)),
                  ),
                  redSwitch(
                    'substitute',
                    '대체공휴일',
                    red.substitute,
                    (v) => notifier.setRedDays(red.copyWith(substitute: v)),
                  ),
                ],
              ),
              _Section(
                title: 'D-day',
                children: [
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
              ),
              _Section(
                title: '반복 일정',
                children: [
                  for (final e in st.recurringEvents)
                    CalendarMarkRow(
                      key: ValueKey('event_row_${e.id}'),
                      title: e.name,
                      detail: recurringRuleText(e),
                      onTap: () =>
                          editRecurringEvent(context, ref, existing: e),
                    ),
                  CalendarMarkAddButton(
                    key: const ValueKey('event_add'),
                    label: '반복 일정 추가',
                    onPressed: () => editRecurringEvent(context, ref),
                  ),
                ],
              ),
              _Section(
                title: '머리줄에 보일 노드',
                children: [
                  for (final r in st.areaRootsAt(st.todayIndex))
                    ..._branch(c, st, r, 0),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 영역 트리 한 가지: 영역은 늘 1행(스위치 없음), 그 아래 노드마다 머리줄에
  /// 보이기 스위치.
  List<Widget> _branch(AppColors c, AppState st, TreeNode n, int depth) {
    final kids = st.tree.kidsOf(n.id);
    final open = !_folded.contains(n.id);
    return [
      TreeRow(
        key: ValueKey('design_row_${n.id}'),
        depth: depth,
        strong: n.isRoot,
        dimmed: n.isExpired,
        color: nodeDotColor(st, n.id) ?? AppColors.areaFallback,
        title: n.name,
        expanded: kids.isEmpty ? null : open,
        onToggle: () => setState(() {
          if (!_folded.remove(n.id)) _folded.add(n.id);
        }),
        trailing: [
          if (!n.isRoot)
            Switch(
              key: ValueKey('design_in_header_${n.id}'),
              value: n.inHeader,
              onChanged: (v) =>
                  ref.read(appStateProvider.notifier).setNodeInHeader(n.id, v),
            ),
        ],
      ),
      if (open)
        for (final k in kids) ..._branch(c, st, k, depth + 1),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
