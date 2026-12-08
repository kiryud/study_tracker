// 대시보드 위젯 카탈로그에 더한 위젯 본문(issues_1208 S-2~S-5): 오늘의 투두,
// 내 영역, 분석 위젯(공부 시간·계획 대비·영역별 시간)과 기간·비교 계산.
// 분석 위젯의 수치는 분석 화면과 같은 계산(app_stats)을 그대로 쓴다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/app_stats.dart';
import '../../../models/domain_models.dart';
import '../../../models/reminder_today.dart';
import '../../widget/common/clipped_column.dart';
import '../../widget/common/node_color.dart';
import '../../widget/common/node_picker_sheet.dart';
import '../../widget/common/tracker_block_message.dart';

/// 기간형 위젯의 한 기간: 첫날·끝날과 이름
typedef DashSpan = ({int s, int e, String label});

/// 기간형 위젯의 기간([per]: '7d' | 'week' | 'month')을 [offset]만큼 옮긴 것.
/// 0이 지금 기간, -1이 바로 앞 기간. 달은 분석 '월별'과 같은 달력 달.
DashSpan dashSpan(AppState st, String per, int offset) {
  final today = st.todayIndex;
  switch (per) {
    case '7d':
      final e = today + offset * 7;
      return (
        s: e - 6,
        e: e,
        label: switch (offset) {
          0 => '최근 7일',
          -1 => '그 전 7일',
          _ =>
            '${StudyDateUtils.formatMonthDay(e - 6)}~${StudyDateUtils.formatMonthDay(e)}',
        },
      );
    case 'month':
      var m = monthOf(today);
      for (var i = 0; i < -offset; i++) {
        m = monthOf(m.s - 1);
      }
      final first = StudyDateUtils.dateFromDayIndex(m.s);
      return (
        s: m.s,
        e: m.e,
        label: switch (offset) {
          0 => '이번 달',
          -1 => '지난달',
          _ => '${first.year}년 ${first.month}월',
        },
      );
    default:
      final s = st.weekStartOf(today) + offset * 7;
      return (
        s: s,
        e: s + 6,
        label: switch (offset) {
          0 => '이번 주',
          -1 => '지난주',
          _ => '${-offset}주 전',
        },
      );
  }
}

/// 기간의 공부 시간(분): 분석과 같은 계산, 아직 오지 않은 날은 뺀다
int dashSpanMinutes(AppState st, DashSpan span) =>
    totalMinutes(st, span.s, math.min(span.e, st.todayIndex)).round();

/// 부호 붙인 시간 차이: '+1시간 20분', '−30분', '±0분'
String signedDuration(int minutes) {
  final abs = StudyDateUtils.formatDurationMinutes(minutes.abs());
  if (minutes == 0) return '±$abs';
  return minutes > 0 ? '+$abs' : '−$abs';
}

/// 비교 줄: '지난주보다 +1시간'
String compareLine(DashSpan prev, String delta) => '${prev.label}보다 $delta';

/// 데이터가 없을 때: 한 줄 안내와 그 화면으로 가는 버튼(issues_1208 S-5)
class DashEmpty extends StatelessWidget {
  const DashEmpty({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClippedColumn(
      children: [
        Text(
          message,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.5, color: c.mute),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('dash_empty_action'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: onAction,
            child: Text(
              actionLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}

/// 오늘의 투두(리마인더 소속, S-2): 목록과 체크. 위젯 안에서 바로 체크한다.
class DashTodoBody extends ConsumerWidget {
  const DashTodoBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final list = st.todayTodos;
    if (list.isEmpty) {
      return DashEmpty(
        message: '오늘 할 투두가 없어요',
        actionLabel: '리마인더 투두로',
        onAction: () =>
            notifier.navigateTo(mainTab: .reminder, reminderBranch: .todo),
      );
    }
    final left = list.where((t) => !t.done).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 위젯 높이를 넘으면 목록만 안에서 스크롤(R의 계층 목록과 같음)
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('dash_todo_list'),
            child: Column(
              children: [
                for (final t in list)
                  InkWell(
                    key: ValueKey('dash_todo_${t.id}'),
                    onTap: () => notifier.toggleTodo(t.id, !t.done),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: Checkbox(
                              value: t.done,
                              onChanged: (v) =>
                                  notifier.toggleTodo(t.id, v ?? false),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: t.done ? c.mute : c.ink,
                                decoration: t.done
                                    ? TextDecoration.lineThrough
                                    : null,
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
        ),
        Text(
          left > 0 ? '남은 투두 $left' : '오늘 투두를 다 했어요',
          key: const ValueKey('dash_todo_left'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: c.mute),
        ),
      ],
    );
  }
}

/// 내 영역(플래너 소속, S-3): 만료되지 않은 영역마다 이번 주 시간과 오늘
/// 계획 수. 줄을 누르면 영역 관리의 그 영역 그래프로, 아래 버튼으로 영역
/// 추가(구조 편집)·계획 추가(노드 고르기 → 계획 입력)를 시작한다.
class DashAreasBody extends ConsumerWidget {
  const DashAreasBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final today = st.todayIndex;
    final areas = st.areaRootsAt(today).where((r) => !r.isExpired).toList();

    void request(PlannerRequest r) {
      final block = notifier.requestPlanner(r);
      if (block != null) context.showLeaveBlocked(block);
    }

    Future<void> addPlan() async {
      final picked = await showNodePickerSheet(
        context,
        title: '계획을 세울 노드',
        verb: '이 노드에 계획 세우기',
        allowPlanLink: false,
      );
      final id = picked?.nodeId;
      if (id == null || !context.mounted) return;
      request(PlanInputRequest(id));
    }

    final buttons = Row(
      children: [
        Flexible(
          child: TextButton.icon(
            key: const ValueKey('dash_area_add'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: () => request(const AreaAddRequest()),
            icon: const Icon(LucideIcons.plus, size: 15),
            label: const Text(
              '영역 추가',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Flexible(
          child: TextButton.icon(
            key: const ValueKey('dash_plan_add'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: areas.isEmpty ? null : addPlan,
            icon: const Icon(LucideIcons.calendarPlus, size: 15),
            label: const Text(
              '계획 추가',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );

    if (areas.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '아직 영역이 없어요',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: c.mute),
          ),
          const Spacer(),
          buttons,
        ],
      );
    }

    // 이번 주 영역별 시간: 분석 영역별 시간과 같은 계산
    final week = dashSpan(st, 'week', 0);
    final weekByArea = <String?, double>{};
    for (final day in minutesByDayAndArea(
      st,
      week.s,
      math.min(week.e, today),
    ).values) {
      for (final MapEntry(:key, :value) in day.entries) {
        weekByArea[key] = (weekByArea[key] ?? 0) + value;
      }
    }
    // 오늘 계획 수: '오늘 계획된 항목'과 같은 계획을 영역별로 센다
    final todayPlans = <String, int>{};
    for (final b in st.bars) {
      if (b.startDay > today || b.endDay < today) continue;
      if (!st.shownOn(b.laneId, today)) continue;
      final root = st.tree.rootOf(b.laneId)?.id;
      if (root != null) todayPlans[root] = (todayPlans[root] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('dash_area_list'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final a in areas)
                  InkWell(
                    key: ValueKey('dash_area_${a.id}'),
                    onTap: () => request(AreaFocusRequest(a.id)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: nodeDotColor(st, a.id) ?? c.mute,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              a.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: c.ink),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '오늘 계획 ${todayPlans[a.id] ?? 0} · 이번 주 '
                              '${StudyDateUtils.formatDurationMinutes((weekByArea[a.id] ?? 0).round())}',
                              key: ValueKey('dash_area_stat_${a.id}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(fontSize: 11.5, color: c.mute),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        buttons,
      ],
    );
  }
}

/// 분석 위젯 공통: 기간 이름 + 큰 값 + 설명 줄 + (비교 줄). 분석 요약 카드
/// (공부 시간·계획 대비)와 같은 내용을 위젯 크기에 맞춘 것.
class _DashBigValue extends StatelessWidget {
  const _DashBigValue({
    required this.id,
    required this.period,
    required this.value,
    required this.sub,
    this.compare,
  });

  final String id;
  final String period;
  final String value;
  final String sub;
  final String? compare;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClippedColumn(
      children: [
        Text(
          period,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: c.mute),
        ),
        Text(
          value,
          key: ValueKey('dash_${id}_value'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: c.mute),
        ),
        if (compare != null)
          Text(
            compare!,
            key: ValueKey('dash_${id}_compare'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: c.priText),
          ),
      ],
    );
  }
}

/// 공부 시간(분석 소속, S-4): 분석 요약 카드 '공부 시간'과 같은 계산
/// ([totalMinutes]). 하루 평균은 지난 날 수로 나눈다.
class DashStudyTimeBody extends ConsumerWidget {
  const DashStudyTimeBody({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final per = st.dashboardPeriods[id] ?? 'week';
    final cmp = DashCompare.fromKey(st.dashboardCompare[id]);
    final span = dashSpan(st, per, 0);
    final mins = dashSpanMinutes(st, span);
    if (mins == 0) {
      return DashEmpty(
        message: '${span.label} 공부 기록이 없어요',
        actionLabel: '트래커로',
        onAction: () => notifier.selectMainTab(.tracker),
      );
    }
    final days = math.min(span.e, st.todayIndex) - span.s + 1;
    final prev = dashSpan(st, per, -1);
    return _DashBigValue(
      id: id,
      period: span.label,
      value: StudyDateUtils.formatDurationMinutes(mins),
      sub: '하루 평균 ${StudyDateUtils.formatDurationMinutes(mins / days)}',
      compare: cmp == .previous
          ? compareLine(prev, signedDuration(mins - dashSpanMinutes(st, prev)))
          : null,
    );
  }
}

/// 계획 대비(분석 소속, S-4): 분석 요약 카드 '계획 대비'와 같은 계산
/// ([planCheckCounts], [percentOf]).
class DashPlanRateBody extends ConsumerWidget {
  const DashPlanRateBody({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final per = st.dashboardPeriods[id] ?? 'week';
    final cmp = DashCompare.fromKey(st.dashboardCompare[id]);
    final span = dashSpan(st, per, 0);
    final now = planCheckCounts(st, span.s, span.e);
    if (now.planned == 0) {
      return DashEmpty(
        message: '${span.label} 확인할 계획이 없어요',
        actionLabel: '플래너로',
        onAction: () =>
            notifier.navigateTo(mainTab: .planner, plannerSub: .planner),
      );
    }
    final prev = dashSpan(st, per, -1);
    final before = planCheckCounts(st, prev.s, prev.e);
    final delta =
        percentOf(now.done, now.planned) -
        percentOf(before.done, before.planned);
    return _DashBigValue(
      id: id,
      period: span.label,
      value: '${percentOf(now.done, now.planned)}%',
      sub: '${now.done}/${now.planned} 했음',
      compare: cmp == .previous
          ? compareLine(
              prev,
              before.planned == 0
                  ? '비교할 계획 없음'
                  : '${delta > 0
                        ? '+'
                        : delta < 0
                        ? '−'
                        : '±'}${delta.abs()}%p',
            )
          : null,
    );
  }
}

/// 영역별 시간(분석 소속, 2×1, S-4): 분석 '우선순위와 실제 노력'처럼 영역
/// 순서대로 막대. 시간은 [minutesByDayAndArea](영역 안 겹침은 한 번).
class DashAreaTimeBody extends ConsumerWidget {
  const DashAreaTimeBody({super.key, required this.id});

  final String id;

  static Map<String?, double> _byArea(AppState st, DashSpan span) {
    final out = <String?, double>{};
    final e = math.min(span.e, st.todayIndex);
    for (final day in minutesByDayAndArea(st, span.s, e).values) {
      for (final MapEntry(:key, :value) in day.entries) {
        out[key] = (out[key] ?? 0) + value;
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final per = st.dashboardPeriods[id] ?? 'week';
    final cmp = DashCompare.fromKey(st.dashboardCompare[id]);
    final span = dashSpan(st, per, 0);
    final now = _byArea(st, span);
    if (now.values.every((v) => v <= 0)) {
      return DashEmpty(
        message: '${span.label} 영역별 기록이 없어요',
        actionLabel: '트래커로',
        onAction: () => notifier.selectMainTab(.tracker),
      );
    }
    final prevSpan = dashSpan(st, per, -1);
    final prev = cmp == .previous ? _byArea(st, prevSpan) : null;
    final areas = [
      for (final r in st.areaRootsAt(math.min(span.e, st.todayIndex)))
        if ((now[r.id] ?? 0) > 0 || (prev?[r.id] ?? 0) > 0) r,
    ];
    final maxMin = now.values.fold<double>(1, math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          cmp == .previous ? '${span.label} · ${prevSpan.label}보다' : span.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: c.mute),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ClippedColumn(
            children: [
              for (final a in areas)
                Padding(
                  key: ValueKey('dash_area_time_${a.id}'),
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: LayoutBuilder(
                    builder: (context, box) => Row(
                      children: [
                        // 이름·시간 칸은 줄 폭의 몫으로(막대가 나머지)
                        SizedBox(
                          width: box.maxWidth * 0.22,
                          child: Text(
                            a.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.ink),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              value: ((now[a.id] ?? 0) / maxMin).clamp(
                                0.0,
                                1.0,
                              ),
                              backgroundColor: c.surf2,
                              color: nodeDotColor(st, a.id) ?? c.pri,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: box.maxWidth * (prev == null ? 0.22 : 0.36),
                          child: Text(
                            [
                              StudyDateUtils.formatDurationMinutes(
                                (now[a.id] ?? 0).round(),
                              ),
                              if (prev != null)
                                signedDuration(
                                  ((now[a.id] ?? 0) - (prev[a.id] ?? 0))
                                      .round(),
                                ),
                            ].join(' '),
                            key: ValueKey('dash_area_time_text_${a.id}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: TextStyle(fontSize: 11.5, color: c.mute),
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
