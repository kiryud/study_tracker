import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/app_stats.dart';
import '../../../models/domain_models.dart';
import '../../widget/common/custom_input_scaffold.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/node_color.dart';
import '../../../models/plan_progress.dart';
import '../../../core/utils/new_id.dart';
import '../../widget/common/action_sheet.dart';

class AnalysisPage extends ConsumerWidget {
  const AnalysisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appStateProvider);
    return switch (st.analysisSubTab) {
      .views => const _AnalysisViewsScreen(),
      .graph => const _AnalysisGraphScreen(),
      .retro => const _RetroListScreen(),
    };
  }
}

class _AnalysisViewsScreen extends ConsumerStatefulWidget {
  const _AnalysisViewsScreen();

  @override
  ConsumerState<_AnalysisViewsScreen> createState() =>
      _AnalysisViewsScreenState();
}

class _AnalysisViewsScreenState extends ConsumerState<_AnalysisViewsScreen> {
  String _preset = 'week'; // 'today' | 'week' | '7d' | 'month' | custom id
  int _monthOffset = 0;

  (int start, int end, String label, List<String>? lanes) _resolvePeriod(
    AppState st,
  ) {
    final custom = st.customAnalysisViews
        .where((c) => c.id == _preset)
        .firstOrNull;
    if (custom != null) {
      return (
        custom.startDay,
        math.min(custom.endDay, st.todayIndex),
        custom.name,
        custom.lanes,
      );
    }
    if (_preset == 'today') {
      return (st.todayIndex, st.todayIndex, '오늘', null);
    }
    if (_preset == '7d') {
      return (st.todayIndex - 6, st.todayIndex, '최근 7일', null);
    }
    if (_preset == 'month') {
      final dObj = StudyDateUtils.dateFromDayIndex(st.todayIndex);
      final targetFirst = DateTime.utc(dObj.year, dObj.month + _monthOffset, 1);
      final targetLast = DateTime.utc(
        targetFirst.year,
        targetFirst.month + 1,
        0,
      );
      final s = StudyDateUtils.dayIndexFromDate(targetFirst);
      final e = math.min(
        st.todayIndex,
        StudyDateUtils.dayIndexFromDate(targetLast),
      );
      return (s, e, '${targetFirst.year}년 ${targetFirst.month}월', null);
    }
    // week
    return (st.weekStartOf(st.todayIndex), st.todayIndex, '이번 주', null);
  }

  Future<void> _openCreateCustomViewSheet(AppState st) async {
    final nameCtrl = TextEditingController();
    int sDay = st.todayIndex - 29;
    int eDay = st.todayIndex;
    final selectedLanes = <String>{};

    Future<int?> pickDay(BuildContext ctx, int initial) async {
      final (first, last) = StudyDateUtils.pickerBounds(initial);
      final d = await showDatePicker(
        context: ctx,
        initialDate: StudyDateUtils.dateFromDayIndex(initial),
        firstDate: first,
        lastDate: last,
      );
      return d == null ? null : StudyDateUtils.dayIndexFromDate(d);
    }

    await showActionSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => ActionSheet(
          title: '보기 만들기',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('취소', maxLines: 1),
            ),
            FilledButton(
              key: const ValueKey('view_save'),
              onPressed: () {
                final cv = CustomAnalysisView(
                  id: newId('cv'),
                  name: nameCtrl.text.trim().isEmpty
                      ? '내 보기'
                      : nameCtrl.text.trim(),
                  startDay: sDay,
                  endDay: eDay,
                  lanes: selectedLanes.isEmpty ? null : selectedLanes.toList(),
                );
                ref.read(appStateProvider.notifier).addCustomAnalysisView(cv);
                setState(() => _preset = cv.id);
                Navigator.of(ctx).pop();
                context.showAppSnackBar('보기를 만들었어요.');
              },
              child: const Text('저장', maxLines: 1),
            ),
          ],
          children: [
            TextField(
              controller: nameCtrl,
              maxLines: 1,
              decoration: const InputDecoration(
                labelText: '이름',
                hintText: '예: 수능 수학 · 최근 30일',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('view_start'),
                    onPressed: () async {
                      final d = await pickDay(ctx, sDay);
                      if (d != null) {
                        setLocal(() {
                          sDay = d;
                          if (eDay < d) eDay = d;
                        });
                      }
                    },
                    child: Text(
                      '시작: ${StudyDateUtils.formatMonthDayWeek(sDay)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('view_end'),
                    onPressed: () async {
                      final d = await pickDay(ctx, eDay);
                      if (d != null) {
                        setLocal(() {
                          eDay = d;
                          if (sDay > d) sDay = d;
                        });
                      }
                    },
                    child: Text(
                      '끝: ${StudyDateUtils.formatMonthDayWeek(eDay)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ChipRow(
              spacing: 6,
              children: [
                for (final l in st.lanes)
                  FilterChip(
                    label: Text(
                      l.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: selectedLanes.contains(l.id),
                    onSelected: (on) => setLocal(() {
                      if (on) {
                        selectedLanes.add(l.id);
                      } else {
                        selectedLanes.remove(l.id);
                      }
                    }),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openCardDetailSheet({
    required String kind,
    required RetroCondition condition,
    required String title,
    required String periodLabel,
    required String condText,
    required int planCount,
    required int doneCount,
    required int totalMinutes,
    required Map<String, double> byLane,
  }) {
    final st = ref.read(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    showActionSheet<void>(
      context,
      builder: (ctx) {
        final c = ctx.colors;
        final sortedLanes = byLane.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.ink),
                ),
              ),
              const SizedBox(width: 12),
              Text(value, maxLines: 1, style: TextStyle(color: c.mute)),
            ],
          ),
        );

        return ActionSheet(
          title: '$title · $periodLabel',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('나가기', maxLines: 1),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                notifier.startRetroDraft(
                  RetroDocument(
                    id: newId('retro'),
                    date: st.todayIndex,
                    title: '',
                    units: [
                      RetroUnit(
                        kind: kind == 'time' ? 'time' : 'plan',
                        conditionLabel: condText,
                        condition: condition,
                        plannedCount: planCount,
                        doneCount: doneCount,
                        totalMinutes: totalMinutes,
                        topLanes: sortedLanes
                            .take(4)
                            .map((e) => MapEntry(e.key, e.value.round()))
                            .toList(),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('회고하기', maxLines: 1),
            ),
          ],
          children: [
            Text(
              condText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: c.mute),
            ),
            const SizedBox(height: 12),
            if (kind == 'time')
              for (final e in sortedLanes.take(6))
                line(
                  e.key == 'none' ? '영역 없음' : st.nodePath(e.key),
                  StudyDateUtils.formatDurationMinutes(e.value),
                )
            else ...[line('세운 계획', '$planCount건'), line('했음', '$doneCount건')],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    final (s, e, label, lanes) = _resolvePeriod(st);
    final map = minutesByDayAndNode(st, s, e, lanes);
    final daysCount = (e - s + 1).clamp(1, 366);
    final dayTotals = List.generate(
      daysCount,
      (i) => (map[s + i]?.values ?? const <double>[]).fold<double>(
        0,
        (a, b) => a + b,
      ),
    );
    final totalMins = dayTotals.fold<double>(0, (a, b) => a + b);

    final byLane = <String, double>{};
    for (final dayMap in map.values) {
      for (final entry in dayMap.entries) {
        byLane[entry.key] = (byLane[entry.key] ?? 0) + entry.value;
      }
    }

    final checkCounts = planCheckCounts(st, s, e, lanes);
    final planN = checkCounts.planned;
    final doneN = checkCounts.done;
    final routineCounts = routineHistoryCounts(st.routines, st.todayIndex);

    final okRev = st.reviews.where((x) => x.status == .succeeded).length;
    final ingRev = st.reviews.where((x) => x.status == .inProgress).length;
    final expRev = st.reviews.where((x) => x.status == .expired).length;

    // ver.1.0.1: '이번 주' 날짜별 시간은 아직 오지 않은 날까지 월~일 7칸 모두 표시
    final chartDays = _preset == 'week'
        ? List.generate(7, (k) => s + k)
        : List.generate(daysCount, (k) => s + k);
    final chartMax = dayTotals.fold<double>(60, math.max);

    final curPriority = st.priorityAtDay(e);
    final areaMins = <String, double>{};
    for (final entry in byLane.entries) {
      final area = entry.key == 'none'
          ? '영역 없음'
          : (st.nodeArea(entry.key) ?? '기타');
      areaMins[area] = (areaMins[area] ?? 0) + entry.value;
    }
    final maxAreaMin = areaMins.values.fold<double>(1, math.max);
    final condText =
        '${StudyDateUtils.formatMonthDayWeek(s)}${e > s ? ' ~ ${StudyDateUtils.formatMonthDayWeek(e)}' : ''} · 분야 ${lanes != null ? lanes.map((id) => st.laneById(id)?.shortLabel ?? id).join(', ') : '전체'}';

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 56),
          children: [
            // 기본 보기 + 사용자 보기 + 보기 만들기 칩
            ChipRow(
              spacing: 6,
              children: [
                for (final p in const [
                  ('today', '오늘'),
                  ('week', '이번 주'),
                  ('7d', '최근 7일'),
                  ('month', '월별'),
                ])
                  ChoiceChip(
                    label: Text(
                      p.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: _preset == p.$1,
                    onSelected: (_) => setState(() {
                      _preset = p.$1;
                      _monthOffset = 0;
                    }),
                  ),
                for (final cv in st.customAnalysisViews)
                  ChoiceChip(
                    label: Text(
                      cv.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: _preset == cv.id,
                    onSelected: (_) => setState(() => _preset = cv.id),
                  ),
                ActionChip(
                  avatar: Icon(LucideIcons.plus, size: 15, color: c.priText),
                  label: Text(
                    '보기 만들기',
                    style: TextStyle(color: c.priText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () => _openCreateCustomViewSheet(st),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (_preset == 'month')
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _monthOffset--),
                    icon: const Icon(LucideIcons.chevronLeft, size: 18),
                  ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (_preset == 'month')
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _monthOffset >= 0
                        ? null
                        : () => setState(() => _monthOffset++),
                    icon: const Icon(LucideIcons.chevronRight, size: 18),
                  ),
              ],
            ),
            Text(
              condText,
              style: TextStyle(fontSize: 12, color: c.mute),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),

            // 요약 카드 4종
            // 카드 높이는 글자 배율을 반영해 내용(제목·큰 값·설명)이 들어가게 잡는다.
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: context.bodyWindowSize.atLeastMedium ? 4 : 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: _SummaryStatCard.heightFor(context),
              ),
              children: [
                _SummaryStatCard(
                  title: '공부 시간',
                  bigValue: StudyDateUtils.formatDurationMinutes(totalMins),
                  subText:
                      '하루 평균 ${StudyDateUtils.formatDurationMinutes(totalMins / daysCount)}',
                  onTap: () => _openCardDetailSheet(
                    kind: 'time',
                    condition: RetroCondition(
                      fromDay: s,
                      toDay: e,
                      nodes: lanes,
                    ),
                    title: '공부 시간',
                    periodLabel: label,
                    condText: condText,
                    planCount: planN,
                    doneCount: doneN,
                    totalMinutes: totalMins.round(),
                    byLane: byLane,
                  ),
                ),
                _SummaryStatCard(
                  title: '계획 대비',
                  bigValue: '${percentOf(doneN, planN)}%',
                  subText: '$doneN/$planN 했음',
                  onTap: () => _openCardDetailSheet(
                    kind: 'plan',
                    condition: RetroCondition(
                      fromDay: s,
                      toDay: e,
                      nodes: lanes,
                    ),
                    title: '계획 대비',
                    periodLabel: label,
                    condText: condText,
                    planCount: planN,
                    doneCount: doneN,
                    totalMinutes: totalMins.round(),
                    byLane: byLane,
                  ),
                ),
                _SummaryStatCard(
                  title: '복습',
                  bigValue: '$okRev / ${okRev + ingRev + expRev}',
                  subText: '성공 $okRev · 진행 $ingRev · 만료 $expRev',
                  onTap: () => notifier.selectMainTab(.reminder),
                ),
                _SummaryStatCard(
                  title: '루틴',
                  bigValue:
                      '${percentOf(routineCounts.done, routineCounts.total)}%',
                  subText: '지난 6일 달성',
                  onTap: () => notifier.selectMainTab(.reminder),
                ),
              ],
            ),

            // 날짜별 시간 막대 차트 (이번 주는 월~일 7칸 모두 고정 표시)
            if (chartDays.length > 1) ...[
              const SizedBox(height: 20),
              Text(
                '날짜별 시간',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final d in chartDays)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: chartDays.length > 14 ? 1.0 : 3.0,
                          ),
                          child: Builder(
                            builder: (_) {
                              final isFuture = d > e;
                              final val = isFuture ? 0.0 : (dayTotals[d - s]);
                              final dtObj = StudyDateUtils.dateFromDayIndex(d);
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: isFuture
                                          ? Container(height: 1, color: c.line)
                                          : FractionallySizedBox(
                                              heightFactor: (val / chartMax)
                                                  .clamp(0.03, 1.0),
                                              widthFactor: 1,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: d == st.todayIndex
                                                      ? c.pri
                                                      : c.pri.withValues(
                                                          alpha: 0.55,
                                                        ),
                                                  borderRadius:
                                                      const BorderRadius.vertical(
                                                        top: Radius.circular(4),
                                                      ),
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                  if (chartDays.length <= 14) ...[
                                    const SizedBox(height: 4),
                                    // 7일 이하면 날짜와 요일을 한 줄짜리 글자 두 개로 쌓는다.
                                    for (final line
                                        in chartDays.length <= 7
                                            ? [
                                                '${dtObj.month}/${dtObj.day}',
                                                StudyDateUtils.weekdayOf(d),
                                              ]
                                            : ['${dtObj.day}'])
                                      Text(
                                        line,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          height: 1.2,
                                          fontWeight: d == st.todayIndex
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: isFuture
                                              ? c.mute.withValues(alpha: 0.5)
                                              : (d == st.todayIndex
                                                    ? c.pri
                                                    : c.mute),
                                        ),
                                      ),
                                  ],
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

            // 우선순위와 실제 노력 비교
            const SizedBox(height: 22),
            Row(
              children: [
                Text(
                  '우선순위와 실제 노력',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(width: 8),
                if (curPriority != null)
                  Flexible(
                    child: Text(
                      '${curPriority.name} 순서',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (idx, area) in [
              for (final r in st.areaRootsAt(e)) r.name,
            ].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surf2,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${idx + 1}',
                        style: TextStyle(fontSize: 11, color: c.ink),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      child: Text(
                        area,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.ink),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          minHeight: 10,
                          value: ((areaMins[area] ?? 0) / maxAreaMin).clamp(
                            0.0,
                            1.0,
                          ),
                          backgroundColor: c.surf2,
                          color: areaColorOf(st, area),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 82,
                      child: Text(
                        StudyDateUtils.formatDurationMinutes(
                          areaMins[area] ?? 0,
                        ),
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 12, color: c.mute),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

            // 기록 둘러보기
            const SizedBox(height: 22),
            Text(
              '기록 둘러보기 · 누르면 플래너의 그 날로',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            // 플래너 기록과 측정 기록(등록 여부와 상관없이 한 번씩)을 날짜 역순으로
            for (final rec in (studyEntries(
              st,
              s,
              e,
            ).toList()..sort((a, b) => b.day.compareTo(a.day))).take(25))
              InkWell(
                key: ValueKey('browse_${rec.id}'),
                onTap: () {
                  notifier.navigateTo(
                    mainTab: .planner,
                    plannerSub: .calendar,
                    jumpDay: rec.day,
                  );
                  context.showAppSnackBar(
                    '플래너 캘린더의 ${StudyDateUtils.formatMonthDayWeek(rec.day)}로 왔어요.',
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 32,
                        decoration: BoxDecoration(
                          color: nodeDotColor(st, rec.nodeId) ?? c.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 54,
                        child: Text(
                          StudyDateUtils.formatMonthDay(rec.day),
                          style: TextStyle(fontSize: 12, color: c.mute),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13.5, color: c.ink),
                            ),
                            Text(
                              st.nodePath(rec.nodeId),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: c.mute),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        rec.minutes == null
                            ? '한 일'
                            : StudyDateUtils.formatDurationMinutes(
                                rec.minutes!.round(),
                              ),
                        maxLines: 1,
                        style: TextStyle(fontSize: 12, color: c.mute),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.title,
    required this.bigValue,
    required this.subText,
    required this.onTap,
  });

  final String title;
  final String bigValue;
  final String subText;
  final VoidCallback onTap;

  /// 안쪽 여백 24 + 제목(12) + 간격 4 + 큰 값(22) + 간격 8 + 설명(11.5), 줄 높이 1.5배.
  static double heightFor(BuildContext context) {
    final t = MediaQuery.textScalerOf(context);
    return 24 + 4 + 8 + (t.scale(12) + t.scale(22) + t.scale(11.5)) * 1.5;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surf,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.mute),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  bigValue,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                subText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: c.mute),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 분석 서브: 읽기 전용 방사형 계층 마인드맵 그래프 뷰
class _AnalysisGraphScreen extends ConsumerStatefulWidget {
  const _AnalysisGraphScreen();

  @override
  ConsumerState<_AnalysisGraphScreen> createState() =>
      _AnalysisGraphScreenState();
}

/// 그래프 노드 색 진하기의 기준
enum _GraphFill {
  /// 계획 완성도
  completion,

  /// 최근 30일 공부 시간(같은 고리에서 가장 많이 한 노드 대비)
  recentActivity,
}

/// '최근 30일 활동'의 날 수(오늘 포함)
const _activityDays = 30;

class _AnalysisGraphScreenState extends ConsumerState<_AnalysisGraphScreen> {
  _GraphFill _mode = _GraphFill.completion;
  String? _selectedId;

  /// 완성도 = 계획 막대 진행(done)의 합 / 목표(total)의 합. 계획이 없으면 0.
  static double _completionOf(AppState st, Iterable<PlanBar> bars) {
    var done = 0, total = 0;
    for (final b in bars) {
      done += st.doneOf(b);
      total += b.total;
    }
    return total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    // 본문 폭(좌우 여백 14씩 제외)에 맞춰 캔버스 폭을 정한다. 최대 720.
    final w = (context.bodyWidth - 28).clamp(280.0, 720.0);
    const h = 500.0;
    // 바깥 고리 반지름: 라벨 반폭(36)이 캔버스 밖으로 나가지 않게, 최대 235.
    final r2 = math.min(235.0, w / 2 - 14);
    final r1 = r2 * 0.575;
    final cx = w / 2;
    final cy = h / 2;

    final areaGroups = <String, List<LaneTarget>>{};
    for (final l in st.lanes.where((x) => !x.isHidden)) {
      areaGroups.putIfAbsent(l.area, () => []).add(l);
    }
    final areas = areaGroups.entries.toList();
    final recent = minutesRolledUp(
      st,
      st.todayIndex - (_activityDays - 1),
      st.todayIndex,
    );
    double laneMin(LaneTarget l) => recent[l.id] ?? 0;
    double areaMin(List<LaneTarget> ls) =>
        ls.fold(0.0, (a, l) => a + laneMin(l));

    final nodes =
        <
          ({
            String id,
            String label,
            String fullPath,
            double x,
            double y,
            double r,
            Color color,
            double completion,
            double minutes,
            int ring,
          })
        >[
          (
            id: 'root',
            label: '나',
            fullPath: '나',
            x: cx,
            y: cy,
            r: 22,
            color: c.ink,
            completion: _completionOf(
              st,
              st.bars.where(
                (b) => areaGroups.values.any(
                  (ls) => ls.any((l) => l.id == b.laneId),
                ),
              ),
            ),
            minutes: areas.fold(0.0, (a, e) => a + areaMin(e.value)),
            ring: 0,
          ),
        ];
    final edges = <(String, String)>[];

    for (int i = 0; i < areas.length; i++) {
      final ang = (i / areas.length) * 2 * math.pi - math.pi / 2;
      final ax = cx + r1 * math.cos(ang);
      final ay = cy + r1 * math.sin(ang) * 0.9;
      final areaId = 'A_${areas[i].key}';
      nodes.add((
        id: areaId,
        label: areas[i].key,
        fullPath: areas[i].key,
        x: ax,
        y: ay,
        r: 16,
        color: areaColorOf(st, areas[i].key),
        completion: _completionOf(
          st,
          st.bars.where((b) => areas[i].value.any((l) => l.id == b.laneId)),
        ),
        minutes: areaMin(areas[i].value),
        ring: 1,
      ));
      edges.add(('root', areaId));

      final ls = areas[i].value;
      for (int j = 0; j < ls.length; j++) {
        final spread = ls.length > 1 ? (j / (ls.length - 1) - 0.5) * 0.9 : 0.0;
        final ang2 = ang + spread;
        final lx = cx + r2 * math.cos(ang2);
        final ly = cy + r2 * math.sin(ang2) * 0.9;
        nodes.add((
          id: ls[j].id,
          label: ls[j].shortLabel,
          fullPath: ls[j].path,
          x: lx,
          y: ly,
          r: 12,
          color: AppColors.parseHex(ls[j].colorHex),
          completion: _completionOf(
            st,
            st.bars.where((b) => b.laneId == ls[j].id),
          ),
          minutes: laneMin(ls[j]),
          ring: 2,
        ));
        edges.add((areaId, ls[j].id));
      }
    }

    // 활동 진하기: 같은 고리(0 나·1 영역·2 레인)에서 가장 많이 한 노드가 1
    final ringMax = <int, double>{};
    for (final n in nodes) {
      ringMax[n.ring] = math.max(ringMax[n.ring] ?? 0, n.minutes);
    }
    double fillOf(int ring, double minutes, double completion) =>
        switch (_mode) {
          _GraphFill.completion => completion,
          _GraphFill.recentActivity =>
            (ringMax[ring] ?? 0) <= 0 ? 0 : minutes / ringMax[ring]!,
        };

    final selectedNode = nodes.where((n) => n.id == _selectedId).firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 48),
      children: [
        ChipRow(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text(
                '완성도',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: _mode == _GraphFill.completion,
              onSelected: (_) => setState(() => _mode = _GraphFill.completion),
            ),
            ChoiceChip(
              label: const Text(
                '최근 30일 활동',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: _mode == _GraphFill.recentActivity,
              onSelected: (_) =>
                  setState(() => _mode = _GraphFill.recentActivity),
            ),
            Text(
              '실선: 계층 · 파란선: 동일 · 점선: 연관',
              style: TextStyle(fontSize: 12, color: c.mute),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MindmapEdgesPainter(
                        nodes: nodes,
                        edges: edges,
                        links: st.nodeLinks,
                        lineColor: c.line,
                        sameColor: c.pri,
                        relColor: c.amber,
                      ),
                    ),
                  ),
                  for (final n in nodes)
                    Positioned(
                      left: n.x - 36,
                      top: n.y - n.r - 4,
                      width: 72,
                      child: GestureDetector(
                        onTap: n.id == 'root'
                            ? null
                            : () => setState(() => _selectedId = n.id),
                        child: Column(
                          children: [
                            Container(
                              key: ValueKey('graph_node_${n.id}'),
                              width: n.r * 2,
                              height: n.r * 2,
                              decoration: BoxDecoration(
                                color: n.id == 'root'
                                    ? c.surf2
                                    : n.color.withValues(
                                        alpha:
                                            0.2 +
                                            0.5 *
                                                fillOf(
                                                  n.ring,
                                                  n.minutes,
                                                  n.completion,
                                                ),
                                      ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedId == n.id ? c.ink : n.color,
                                  width: _selectedId == n.id ? 2.5 : 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              n.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11, color: c.ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (selectedNode != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surf,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedNode.fullPath,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '완성도: ${(selectedNode.completion * 100).round()}% · 최근 $_activityDays일: ${StudyDateUtils.formatDurationMinutes(selectedNode.minutes)} · 여기서는 보기만 하고 구조 편집은 영역 관리에서 해요.',
                  style: TextStyle(fontSize: 12.5, color: c.mute),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _selectedId = null),
                      child: const Text(
                        '닫기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        notifier.navigateTo(
                          mainTab: .planner,
                          plannerSub: .areas,
                        );
                        context.showAppSnackBar(
                          '영역 관리로 왔어요. 노드 상세에서 고칠 수 있어요.',
                        );
                      },
                      child: const Text(
                        '플래너로 가기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          AllowWrap(
            child: Text(
              '노드를 누르면 설명이 나와요. 여기서는 보기만 하고, 고치는 곳은 영역 관리예요.',
              style: TextStyle(fontSize: 13, color: c.mute),
            ),
          ),
      ],
    );
  }
}

class _MindmapEdgesPainter extends CustomPainter {
  const _MindmapEdgesPainter({
    required this.nodes,
    required this.edges,
    required this.links,
    required this.lineColor,
    required this.sameColor,
    required this.relColor,
  });

  final List<dynamic> nodes;
  final List<(String, String)> edges;
  final List<NodeLink> links;
  final Color lineColor;
  final Color sameColor;
  final Color relColor;

  Offset? _findPos(String id) {
    for (final n in nodes) {
      if (n.id == id) return Offset(n.x as double, n.y as double);
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5;
    for (final (a, b) in edges) {
      final p1 = _findPos(a);
      final p2 = _findPos(b);
      if (p1 != null && p2 != null) {
        canvas.drawLine(p1, p2, p);
      }
    }
    // 동일(곡선)·연관(직선) 연결
    for (final l in links) {
      final m1 = _findPos(l.a);
      final m2 = _findPos(l.b);
      if (m1 == null || m2 == null) continue;
      if (l.kind == 'same') {
        final path = Path()
          ..moveTo(m1.dx, m1.dy)
          ..quadraticBezierTo(
            (m1.dx + m2.dx) / 2 + 24,
            (m1.dy + m2.dy) / 2 - 18,
            m2.dx,
            m2.dy,
          );
        canvas.drawPath(
          path,
          Paint()
            ..color = sameColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      } else {
        canvas.drawLine(
          m1,
          m2,
          Paint()
            ..color = relColor
            ..strokeWidth = 1.4,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MindmapEdgesPainter oldDelegate) =>
      oldDelegate.nodes != nodes || oldDelegate.links != links;
}

/// 분석 서브: 회고 목록 화면
class _RetroListScreen extends ConsumerWidget {
  const _RetroListScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final sorted = [...st.retros]..sort((a, b) => b.date.compareTo(a.date));

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 56),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '회고',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '날짜별 회고 문서 (근거 + 생각 중첩)',
                        style: TextStyle(fontSize: 12, color: c.mute),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => notifier.startRetroDraft(
                    RetroDocument(
                      id: newId('retro'),
                      date: st.todayIndex,
                      title: '',
                      units: const [],
                    ),
                  ),
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text(
                    '새 회고',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final doc in sorted)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => notifier.startRetroDraft(doc),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: c.surf,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          StudyDateUtils.formatMonthDayWeek(doc.date),
                          style: TextStyle(fontSize: 12, color: c.mute),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          doc.title.isEmpty ? '제목 없음' : doc.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '근거 + 생각 ${doc.units.length}개${doc.units.isNotEmpty ? ' · ${doc.units.first.thought}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: c.mute),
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
  }
}

/// 회고 작성 화면 (근거 스냅샷 + '지금 기준으로 다시 보기' + 생각 입력)
class RetroEditScreen extends ConsumerStatefulWidget {
  const RetroEditScreen({super.key});

  @override
  ConsumerState<RetroEditScreen> createState() => _RetroEditScreenState();
}

class _RetroEditScreenState extends ConsumerState<RetroEditScreen> {
  late String _initialJson;
  late TextEditingController _titleCtrl;
  bool _addingUnit = false;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(appStateProvider).editingRetroDraft!;
    _initialJson = jsonEncode(draft.toJson());
    _titleCtrl = TextEditingController(text: draft.title);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final draft = st.editingRetroDraft;
    if (draft == null) return const SizedBox.shrink();

    return CustomInputScaffold(
      title: '회고',
      leadText: '근거(스냅샷)와 생각을 원하는 만큼 중첩해 남길 수 있어요.',
      onExit: () {
        final currentJson = jsonEncode(draft.toJson());
        notifier.closeRetroDraftWithoutSaving();
        if (currentJson != _initialJson) {
          context.showAppSnackBar('저장하지 않아서 바꾼 내용은 사라졌어요.');
        }
      },
      onSave: () {
        notifier.saveCurrentRetroDraft();
        context.showAppSnackBar('회고를 저장했어요.');
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final (first, last) = StudyDateUtils.pickerBounds(draft.date);
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: StudyDateUtils.dateFromDayIndex(draft.date),
                    firstDate: first,
                    lastDate: last,
                  );
                  if (picked != null) {
                    notifier.updateRetroDraft(
                      draft.copyWith(
                        date: StudyDateUtils.dayIndexFromDate(picked),
                      ),
                    );
                  }
                },
                icon: const Icon(LucideIcons.calendar, size: 16),
                label: Text(
                  StudyDateUtils.formatMonthDayWeek(draft.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: '제목 (선택)',
                    hintText: '예: 12월 첫째 주',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      notifier.updateRetroDraft(draft.copyWith(title: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final (idx, u) in draft.units.indexed)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.surf,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.kind == 'plan'
                              ? '계획 대비 실제 · 스냅샷'
                              : u.kind == 'time'
                              ? '노드별 시간 · 스냅샷'
                              : u.kind == 'q'
                              ? '질문 · ${u.question ?? ''}'
                              : '자유 메모',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (u.conditionLabel != null)
                          Text(
                            u.conditionLabel!,
                            style: TextStyle(fontSize: 11.5, color: c.mute),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (u.kind == 'plan')
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '세운 계획 ${u.plannedCount ?? 0} / 했음 ${u.doneCount ?? 0} · 공부 ${StudyDateUtils.formatDurationMinutes(u.totalMinutes ?? 0)}',
                              style: TextStyle(fontSize: 12.5, color: c.ink),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        if (u.kind == 'plan' || u.kind == 'time') ...[
                          const SizedBox(height: 4),
                          if (u.recalculatedNow)
                            if (retroNow(st, u) case final now?)
                              Text(
                                '지금 기준: 세운 계획 ${now.planned} / 했음 ${now.done} · 공부 ${StudyDateUtils.formatDurationMinutes(now.minutes)}',
                                key: ValueKey('retro_now_$idx'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.priText,
                                ),
                              )
                            else
                              const SizedBox.shrink()
                          else if (u.condition != null)
                            TextButton(
                              onPressed: () {
                                final nextUnits = [...draft.units];
                                nextUnits[idx] = u.copyWith(
                                  recalculatedNow: true,
                                );
                                notifier.updateRetroDraft(
                                  draft.copyWith(units: nextUnits),
                                );
                              },
                              child: const Text(
                                '지금 기준으로 다시 보기',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('retro_u_$idx'),
                    initialValue: u.thought,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: '생각을 적어요',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      final nextUnits = [...draft.units];
                      nextUnits[idx] = u.copyWith(thought: val);
                      notifier.updateRetroDraft(
                        draft.copyWith(units: nextUnits),
                      );
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        final nextUnits = [...draft.units]..removeAt(idx);
                        notifier.updateRetroDraft(
                          draft.copyWith(units: nextUnits),
                        );
                      },
                      child: const Text(
                        '이 단위 빼기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _addingUnit = !_addingUnit),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: const Text(
              '근거 + 생각 더하기',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_addingUnit) ...[
            const SizedBox(height: 8),
            ChipRow(
              spacing: 6,
              children: [
                for (final opt in const [
                  ('plan', '계획 대비 실제'),
                  ('time', '노드별 시간 합계'),
                  ('잘한 것', '질문: 잘한 것'),
                  ('아쉬운 것', '질문: 아쉬운 것'),
                  ('memo', '자유 메모'),
                ])
                  ActionChip(
                    label: Text(
                      opt.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () {
                      // 회고 날짜가 속한 주(주 시작~회고 날짜) · 전체 노드
                      final ws = st.weekStartOf(draft.date);
                      final counts = planCheckCounts(st, ws, draft.date);
                      final unit = opt.$1 == 'plan' || opt.$1 == 'time'
                          ? RetroUnit(
                              kind: opt.$1,
                              conditionLabel: '이번 주 · 전체',
                              condition: RetroCondition(
                                fromDay: ws,
                                toDay: draft.date,
                              ),
                              plannedCount: counts.planned,
                              doneCount: counts.done,
                              totalMinutes: totalMinutes(
                                st,
                                ws,
                                draft.date,
                              ).round(),
                            )
                          : opt.$1 == 'memo'
                          ? const RetroUnit(kind: 'memo')
                          : RetroUnit(kind: 'q', question: opt.$1);
                      notifier.updateRetroDraft(
                        draft.copyWith(units: [...draft.units, unit]),
                      );
                      setState(() => _addingUnit = false);
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
