import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_stats.dart';
import 'grouped_bar_chart.dart';

/// 날짜별 공부 시간 그래프(대시보드 '일주일 기록'·분석 '날짜별 시간' 공용).
/// 날마다 전체 막대 + 영역별 막대(영역 루트 색). 범례 기본은 오늘(범위에
/// 오늘이 없으면 범위 안 마지막 지난 날).
class StudyTimeChart extends ConsumerWidget {
  const StudyTimeChart({
    super.key,
    required this.days,
    this.filterNodes,
    this.showDayLabels = true,
    this.chartHeight = 64,
    this.expand = false,
    this.selectionMark = BarSelectionMark.tint,
  });

  /// 이어진 날짜 번호들(오름차순)
  final List<int> days;
  final List<String>? filterNodes;
  final bool showDayLabels;
  final double chartHeight;
  final bool expand;

  /// 고른 날을 표시하는 방법
  final BarSelectionMark selectionMark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final today = st.todayIndex;
    final last = math.min(days.last, today);
    final byDay = last < days.first
        ? const <int, Map<String?, double>>{}
        : minutesByDayAndArea(st, days.first, last, filterNodes);
    // 전체는 영역 합이 아니라 겹치는 시간을 한 번 센 값
    final dayTotal = last < days.first
        ? const <int, double>{}
        : minutesByDay(st, days.first, last, filterNodes);

    // 범위 안에 시간이 있는 영역만, 오늘의 영역 순서대로. 영역 없는 기록은 끝에.
    final used = {for (final m in byDay.values) ...m.keys};
    final series = [
      for (final r in st.areaRootsAt(today))
        if (used.contains(r.id))
          BarSeries(
            key: r.id,
            label: r.name,
            color: r.colorHex == null
                ? AppColors.areaFallback
                : AppColors.parseHex(r.colorHex!),
          ),
      if (used.contains(null))
        BarSeries(key: null, label: '영역 없음', color: c.mute),
    ];

    final groups = [
      for (final d in days)
        BarGroup(
          label: showDayLabels ? StudyDateUtils.weekdayOf(d) : '',
          title: StudyDateUtils.formatMonthDayWeek(d),
          values: byDay[d] ?? const {},
          totalValue: dayTotal[d] ?? 0,
          empty: d > today,
        ),
    ];
    final todayAt = days.indexOf(today);
    final initial = todayAt >= 0
        ? todayAt
        : days.lastIndexWhere((d) => d <= today).clamp(0, days.length - 1);

    return GroupedBarChart(
      groups: groups,
      series: series,
      totalLabel: '전체',
      totalColor: c.ink,
      initialGroup: initial,
      format: StudyDateUtils.formatDurationMinutes,
      chartHeight: chartHeight,
      expand: expand,
      selectionMark: selectionMark,
    );
  }
}
