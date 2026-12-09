import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../widget/chart/study_time_chart.dart';
import '../../widget/common/clipped_column.dart';
import '../../widget/common/motivation_band.dart';
import '../../widget/common/nav_icons.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/reminder_today.dart';
import '../../../models/app_state.dart';
import '../../../models/app_stats.dart';
import '../../../models/domain_models.dart';
import '../../widget/common/node_picker_sheet.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/tracker_block_message.dart';
import 'dashboard_more_widgets.dart';
import 'today_study_graphs.dart';
import 'today_study_levels.dart';
import '../../../core/utils/app_clock.dart';

class DashboardCatalogItem {
  const DashboardCatalogItem({
    required this.id,
    required this.name,
    required this.pageKey,
    required this.pageLabel,
    required this.spanColumns,
    this.hasPeriodOption = false,
  });

  final String id;
  final String name;
  final MainNavTab pageKey;
  final String pageLabel;
  final int spanColumns; // 1 = 1x1, 2 = 2x1
  final bool hasPeriodOption;
}

const Map<String, DashboardCatalogItem> dashboardWidgetCatalog = {
  'study': DashboardCatalogItem(
    id: 'study',
    name: '오늘 공부 시간',
    pageKey: .tracker,
    pageLabel: '트래커',
    spanColumns: 1,
  ),
  // issues_1208b AN: 오늘 공부 시간 그래프 세 가지(써 보고 고르는 시험용)
  'study_bar': DashboardCatalogItem(
    id: 'study_bar',
    name: '오늘 공부 시간 · 막대',
    pageKey: .tracker,
    pageLabel: '트래커',
    spanColumns: 1,
  ),
  'study_donut': DashboardCatalogItem(
    id: 'study_donut',
    name: '오늘 공부 시간 · 도넛',
    pageKey: .tracker,
    pageLabel: '트래커',
    spanColumns: 1,
  ),
  'study_axis': DashboardCatalogItem(
    id: 'study_axis',
    name: '오늘 공부 시간 · 시간 축',
    pageKey: .tracker,
    pageLabel: '트래커',
    spanColumns: 1,
  ),
  'move': DashboardCatalogItem(
    id: 'move',
    name: '옮길 측정 기록',
    pageKey: .tracker,
    pageLabel: '트래커',
    spanColumns: 1,
  ),
  'today': DashboardCatalogItem(
    id: 'today',
    name: '오늘 계획된 항목',
    pageKey: .planner,
    pageLabel: '플래너',
    spanColumns: 1,
  ),
  'week': DashboardCatalogItem(
    id: 'week',
    name: '일주일 기록',
    pageKey: .analysis,
    pageLabel: '분석',
    spanColumns: 2,
    hasPeriodOption: true,
  ),
  'check': DashboardCatalogItem(
    id: 'check',
    name: '확인 필요',
    pageKey: .planner,
    pageLabel: '플래너',
    spanColumns: 1,
  ),
  'plan': DashboardCatalogItem(
    id: 'plan',
    name: '계획 세우기 권유',
    pageKey: .planner,
    pageLabel: '플래너',
    spanColumns: 1,
  ),
  'rev': DashboardCatalogItem(
    id: 'rev',
    name: '오늘의 복습',
    pageKey: .reminder,
    pageLabel: '리마인더',
    spanColumns: 1,
  ),
  'miss': DashboardCatalogItem(
    id: 'miss',
    name: '어제 놓친 복습',
    pageKey: .reminder,
    pageLabel: '리마인더',
    spanColumns: 1,
  ),
  'routine': DashboardCatalogItem(
    id: 'routine',
    name: '오늘의 루틴',
    pageKey: .reminder,
    pageLabel: '리마인더',
    spanColumns: 1,
  ),
  'stat': DashboardCatalogItem(
    id: 'stat',
    name: '지난 기간 통계',
    pageKey: .analysis,
    pageLabel: '분석',
    spanColumns: 1,
    hasPeriodOption: true,
  ),
  // issues_1208 S-2~S-4
  'todo': DashboardCatalogItem(
    id: 'todo',
    name: '오늘의 투두',
    pageKey: .reminder,
    pageLabel: '리마인더',
    spanColumns: 1,
  ),
  'areas': DashboardCatalogItem(
    id: 'areas',
    name: '내 영역',
    pageKey: .planner,
    pageLabel: '플래너',
    spanColumns: 2,
  ),
  'a_time': DashboardCatalogItem(
    id: 'a_time',
    name: '공부 시간',
    pageKey: .analysis,
    pageLabel: '분석',
    spanColumns: 1,
    hasPeriodOption: true,
  ),
  'a_plan': DashboardCatalogItem(
    id: 'a_plan',
    name: '계획 대비',
    pageKey: .analysis,
    pageLabel: '분석',
    spanColumns: 1,
    hasPeriodOption: true,
  ),
  'a_area': DashboardCatalogItem(
    id: 'a_area',
    name: '영역별 시간',
    pageKey: .analysis,
    pageLabel: '분석',
    spanColumns: 2,
    hasPeriodOption: true,
  ),
};

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  String? _selectedUnregisteredLogId;
  int _weekWidgetOffset = 0;
  int _lastBandTapMs = 0;

  void _onBandTap() {
    // 두 번 누르기 판정은 기기 시각이 바뀌어도 맞도록 단조 시계로
    final now = AppClock.monoMs();
    if (now - _lastBandTapMs < 400) {
      _lastBandTapMs = 0;
      ref.read(appStateProvider.notifier).setSettingsAnchor('band');
      context.push(AppPage.settings.path);
    } else {
      _lastBandTapMs = now;
    }
  }

  Future<void> _openQuickRegisterSheet(TrackerLogEntry log) async {
    final picked = await showNodePickerSheet(context, title: '영역이나 계획 붙이기');
    if (!mounted || picked == null) return;
    ref
        .read(appStateProvider.notifier)
        .registerUnassignedTrackerLog(logId: log.id, target: picked);
    setState(() => _selectedUnregisteredLogId = null);
    context.showAppSnackBar('플래너에 등록했어요.');
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appStateProvider);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_selectedUnregisteredLogId != null) {
          setState(() => _selectedUnregisteredLogId = null);
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 본문 폭(레일·서랍 제외)으로 열 수를 정한다.
          final cols = WindowSize.ofWidth(constraints.maxWidth).atLeastMedium
              ? 4
              : 2;
          const gap = 10.0;
          final rows = _packDenseGrid(st.dashboardWidgets, cols);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 문구가 비어 있으면 띠가 없다(issues_1208b AP)
                if (st.showMotivationBand &&
                    st.motivationQuote.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MotivationBand(
                      quote: st.motivationQuote,
                      onTap: _onBandTap,
                    ),
                  ),
                // 칸 크기: 여백 안쪽에서 잰 폭을 열 수로 나눈다(고정 px를 빼지 않음)
                LayoutBuilder(
                  builder: (context, grid) {
                    final cellSize = (grid.maxWidth - gap * (cols - 1)) / cols;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int r = 0; r < rows.length; r++) ...[
                          SizedBox(
                            height: cellSize,
                            child: Row(
                              children: [
                                for (int i = 0; i < rows[r].length; i++) ...[
                                  if (i > 0) const SizedBox(width: gap),
                                  SizedBox(
                                    width:
                                        rows[r][i].span * cellSize +
                                        (rows[r][i].span - 1) * gap,
                                    height: cellSize,
                                    child: rows[r][i].widgetId == null
                                        ? const SizedBox.shrink()
                                        : _buildWidgetCard(
                                            context,
                                            rows[r][i].widgetId!,
                                            st,
                                          ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (r < rows.length - 1) const SizedBox(height: gap),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        context.push(AppPage.dashboardSettings.path),
                    icon: const Icon(LucideIcons.settings, size: 18),
                    label: const Text('위젯 편집'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// CSS grid-auto-flow: row dense 와 동일하게 빈칸에 뒤따르는 1×1 위젯을 채워 배치
  List<List<({String? widgetId, int span})>> _packDenseGrid(
    List<String> ids,
    int columns,
  ) {
    final valid = ids
        .where((id) => dashboardWidgetCatalog.containsKey(id))
        .toList();
    final used = List<bool>.filled(valid.length, false);
    final rows = <List<({String? widgetId, int span})>>[];

    while (used.contains(false)) {
      int rem = columns;
      final currentRow = <({String? widgetId, int span})>[];
      for (int i = 0; i < valid.length && rem > 0; i++) {
        if (used[i]) continue;
        final span = dashboardWidgetCatalog[valid[i]]!.spanColumns.clamp(
          1,
          columns,
        );
        if (span <= rem) {
          used[i] = true;
          currentRow.add((widgetId: valid[i], span: span));
          rem -= span;
        }
      }
      if (rem > 0) {
        currentRow.add((widgetId: null, span: rem));
      }
      rows.add(currentRow);
    }
    return rows;
  }

  Widget _buildWidgetCard(BuildContext context, String id, AppState st) {
    final c = context.colors;
    final def = dashboardWidgetCatalog[id]!;
    final notifier = ref.read(appStateProvider.notifier);

    VoidCallback onTap = () => notifier.selectMainTab(def.pageKey);
    Widget body;

    switch (id) {
      case 'study':
        // 누르면 트래커 기록의 오늘(하루 시작 시각 기준) 목록으로(AU)
        onTap = () {
          final block = notifier.openTrackerLogDay(st.todayIndex);
          if (block != null) context.showLeaveBlocked(block);
        };
        // 오늘 창 안에서 덮는 시간(겹치면 한 번, 측정 중인 구간 포함)
        final mins = totalMinutes(
          st,
          st.todayIndex,
          st.todayIndex,
          null,
          true,
        ).floor();
        // 한 번 측정(세션)을 한 번으로 센다
        final countToday = st.trackerLogs
            .where(
              (r) =>
                  r.endMs != null &&
                  !r.isExam &&
                  st.dayOf(r.startMs) == st.todayIndex,
            )
            .map((r) => r.sessionId)
            .toSet()
            .length;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              key: const ValueKey('study_total'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: TextStyle(fontSize: 28, color: c.ink),
                children: [
                  TextSpan(text: '${mins ~/ 60}'),
                  TextSpan(
                    text: '시간 ',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                  TextSpan(text: '${mins % 60}'),
                  TextSpan(
                    text: '분',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                ],
              ),
            ),
            // 오늘 기록이 있는 노드(계층별). 높이가 모자라면 목록만 스크롤.
            Expanded(child: TodayStudyLevels(st: st)),
            Row(
              children: [
                if (st.activeRun != null) ...[
                  const MeasuringDot(),
                  const SizedBox(width: 5),
                ],
                Expanded(
                  child: Text(
                    st.activeRun != null
                        ? '측정 중 · ${st.formatTargetPath(st.trackerTarget)}'
                        : '오늘 측정 $countToday번',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: c.mute),
                  ),
                ),
              ],
            ),
          ],
        );
      case 'study_bar' || 'study_donut' || 'study_axis':
        // 칩·위로 밖을 누르면 '오늘 공부 시간'과 같이 기록의 오늘 목록으로
        onTap = () {
          final block = notifier.openTrackerLogDay(st.todayIndex);
          if (block != null) context.showLeaveBlocked(block);
        };
        body = TodayStudyGraph(
          st: st,
          kind: TodayGraphKind.values.firstWhere((k) => k.widgetId == id),
        );
      case 'move':
        onTap = () => notifier.navigateTo(mainTab: .tracker, trackerSub: .log);
        // 미등록 측정은 세션 하나에 한 줄(첫 구간 시각, 구간 합)
        final unregBySession = <String, List<TrackerLogEntry>>{};
        for (final r in st.trackerLogs.where(
          (r) => !r.registered && r.endMs != null,
        )) {
          unregBySession.putIfAbsent(r.sessionId, () => []).add(r);
        }
        final unreg = [
          for (final ss in unregBySession.values)
            (
              log: ss.reduce((a, b) => a.startMs <= b.startMs ? a : b),
              seconds: ss.fold<double>(0, (a, r) => a + r.durationSeconds),
            ),
        ]..sort((a, b) => b.log.startMs.compareTo(a.log.startMs));
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClippedColumn(
                children: [
                  for (final (:log, :seconds) in unreg.take(2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          if (_selectedUnregisteredLogId == log.id) {
                            _openQuickRegisterSheet(log);
                          } else {
                            setState(() => _selectedUnregisteredLogId = log.id);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedUnregisteredLogId == log.id
                                ? c.priC
                                : c.bg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _selectedUnregisteredLogId == log.id
                                  ? c.pri
                                  : c.line,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  StudyDateUtils.formatHmFromEpochMs(
                                    log.startMs,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: c.ink),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  StudyDateUtils.formatDurationSeconds(seconds),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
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
            Text(
              unreg.isEmpty
                  ? '옮길 기록이 없어요'
                  : (_selectedUnregisteredLogId != null
                        ? '한 번 더 누르면 등록'
                        : '눌러서 고르기 (${unreg.length}개)'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: c.mute),
            ),
          ],
        );
      case 'today':
        final todayBars = st.bars
            .where(
              (b) =>
                  b.startDay <= st.todayIndex &&
                  b.endDay >= st.todayIndex &&
                  st.shownOn(b.laneId, st.todayIndex),
            )
            .toList();
        // 목록이 위젯 높이를 다 쓴다(넘치는 줄은 잘려 숨음)
        body = ClippedColumn(
          children: [
            for (final b in todayBars)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: AppColors.parseHex(
                          st.laneById(b.laneId)?.colorHex ?? '#3150D0',
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.ink),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case 'week':
        final per = st.dashboardPeriods['week'] ?? 'week';
        // 기간은 분석과 같은 기간(달은 달력 달), 화살표로 앞 기간들
        final span = dashSpan(st, per, _weekWidgetOffset);
        final days = [for (var d = span.s; d <= span.e; d++) d];
        final tot = dashSpanMinutes(st, span);
        final compare = DashCompare.fromKey(st.dashboardCompare['week']);
        final prev = dashSpan(st, per, _weekWidgetOffset - 1);
        // 분석 소속(issues_1208 S-1): 누르면 분석으로(위젯 기본 동작)
        final titleLabel = span.label;

        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => setState(() => _weekWidgetOffset--),
                  child: Icon(LucideIcons.chevronLeft, size: 16, color: c.mute),
                ),
                Flexible(
                  child: Text(
                    '$titleLabel · ${StudyDateUtils.formatDurationMinutes(tot)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.ink),
                  ),
                ),
                InkWell(
                  onTap: _weekWidgetOffset >= 0
                      ? null
                      : () => setState(() => _weekWidgetOffset++),
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: _weekWidgetOffset >= 0 ? c.line : c.mute,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: StudyTimeChart(
                days: days,
                showDayLabels: per != 'month',
                expand: true,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              compare == .previous
                  ? compareLine(
                      prev,
                      signedDuration(tot - dashSpanMinutes(st, prev)),
                    )
                  : '누르면 분석으로',
              key: const ValueKey('dash_week_bottom'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.mute),
            ),
          ],
        );
      case 'check':
        final openChecks = st.checks.where((x) => x.isOpen).toList();
        // 누르면 확인 필요 목록(특이사항 목록의 '처리할 것')으로(AU)
        onTap = () => context.push(AppPage.specialList.path);
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClippedColumn(
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: TextStyle(fontSize: 26, color: c.ink),
                      children: [
                        TextSpan(text: '${openChecks.length}'),
                        TextSpan(
                          text: '개',
                          style: TextStyle(fontSize: 13, color: c.mute),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            for (final ck in openChecks.take(2))
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  '• ${ck.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: ck.status == .needReason ? c.need : c.amber,
                  ),
                ),
              ),
          ],
        );
      case 'plan':
        onTap = () {
          notifier.navigateTo(
            mainTab: .planner,
            plannerSub: .planner,
            plannerMode: .planEdit,
          );
          context.showAppSnackBar('계획 편집 모드로 열었어요.');
        };
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClippedColumn(
                children: [
                  Text(
                    _planNudge(st),
                    key: const ValueKey('dash_plan_nudge'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: c.ink,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '누르면 플래너 · 계획 편집',
              style: TextStyle(fontSize: 11.5, color: c.mute),
            ),
          ],
        );
      case 'rev':
      case 'miss':
        final isMiss = id == 'miss';
        onTap = () =>
            notifier.navigateTo(mainTab: .reminder, reminderBranch: .review);
        final list = st.reviews
            .where(
              (v) =>
                  v.status == .inProgress &&
                  (isMiss
                      ? v.isMissedAt(st.todayIndex)
                      : v.dueDay == st.todayIndex),
            )
            .toList();
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClippedColumn(
                children: [
                  if (list.isEmpty)
                    Text(
                      isMiss ? '놓친 복습이 없어요' : '오늘 복습이 없어요',
                      style: TextStyle(fontSize: 12.5, color: c.mute),
                    )
                  else
                    for (final r in list.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: AppColors.parseHex(
                                  st.laneById(r.laneId)?.colorHex ?? '#9BA2B0',
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                r.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: c.ink),
                              ),
                            ),
                            Text(
                              '${r.stage + 1}회',
                              style: TextStyle(fontSize: 11, color: c.mute),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            if (isMiss && list.isNotEmpty)
              Text(
                '미룬 것으로 세요 · 눌러서 처리',
                style: TextStyle(fontSize: 11, color: c.amber),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        );
      case 'routine':
        onTap = () =>
            notifier.navigateTo(mainTab: .reminder, reminderBranch: .routine);
        final activeRoutines = st.routines
            .where((r) => r.isActiveOnDay(st.todayIndex))
            .take(3)
            .toList();
        final left = st.reminderLeftToday;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClippedColumn(
                children: [
                  for (final r in activeRoutines)
                    InkWell(
                      onTap: () => notifier.toggleRoutine(
                        r.id,
                        !r.doneOn(st.todayIndex),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: Checkbox(
                                value: r.doneOn(st.todayIndex),
                                onChanged: (v) =>
                                    notifier.toggleRoutine(r.id, v ?? false),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                r.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: r.doneOn(st.todayIndex)
                                      ? c.mute
                                      : c.ink,
                                  decoration: r.doneOn(st.todayIndex)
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
            // 리마인더 오늘 남은 것(루틴·복습·투두, issues_1208 J-2)
            Text(
              left > 0 ? '오늘 남은 것 $left' : '오늘 할 것을 다 했어요',
              key: const ValueKey('dash_reminder_left'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.mute),
            ),
          ],
        );
      case 'todo':
        onTap = () =>
            notifier.navigateTo(mainTab: .reminder, reminderBranch: .todo);
        body = const DashTodoBody();
      case 'areas':
        onTap = () =>
            notifier.navigateTo(mainTab: .planner, plannerSub: .areas);
        body = const DashAreasBody();
      case 'a_time':
        body = DashStudyTimeBody(id: id);
      case 'a_plan':
        body = DashPlanRateBody(id: id);
      case 'a_area':
        body = DashAreaTimeBody(id: id);
      case 'stat':
        final per = st.dashboardPeriods['stat'] ?? 'week';
        // 지난 기간(지난주·지난달·그 전 7일)
        final span = dashSpan(st, per, -1);
        final spanMins = dashSpanMinutes(st, span);
        final spanChecks = planCheckCounts(st, span.s, span.e);
        final compare = DashCompare.fromKey(st.dashboardCompare['stat']);
        final prev = dashSpan(st, per, -2);
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClippedColumn(
                children: [
                  Text(
                    '${span.label} ${StudyDateUtils.formatDurationMinutes(spanMins)}',
                    key: const ValueKey('dash_stat_time'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '계획 대비 ${percentOf(spanChecks.done, spanChecks.planned)}%',
                    key: const ValueKey('dash_stat_plan'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.mute),
                  ),
                  if (compare == .previous)
                    Text(
                      compareLine(
                        prev,
                        signedDuration(spanMins - dashSpanMinutes(st, prev)),
                      ),
                      key: const ValueKey('dash_stat_compare'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: c.priText),
                    ),
                ],
              ),
            ),
            Text(
              '누르면 분석으로 이동',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.mute),
            ),
          ],
        );
      default:
        throw ArgumentError.value(id, 'id', '카탈로그에 없는 위젯');
    }

    return Material(
      key: ValueKey('dash_card_$id'),
      color: c.surf,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(mainTabIcon(def.pageKey), size: 14, color: c.mute),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      def.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: c.mute,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// ver.1.0.1 대시보드 설정 페이지 (하단 내비 없음)
class DashboardSettingsPage extends ConsumerStatefulWidget {
  const DashboardSettingsPage({super.key});

  @override
  ConsumerState<DashboardSettingsPage> createState() =>
      _DashboardSettingsPageState();
}

class _DashboardSettingsPageState extends ConsumerState<DashboardSettingsPage> {
  String _filter = 'all';

  /// 배치된 위젯 목록(끌어 놓은 자리가 이 목록 아래인지 재는 데 쓴다)
  final _placedKey = GlobalKey();

  /// 끌고 있는 배치된 위젯
  String? _draggingId;

  /// 끌고 있는 손가락·마우스의 마지막 화면 위치
  Offset? _pointer;

  /// 목록 아래로 끌어내려 뺀 위젯. 놓은 뒤 목록이 부르는 순서 바꾸기는 무시한다
  String? _removedByDrag;

  /// 끌기를 놓은 자리가 배치된 위젯 목록보다 아래(배치되지 않은 구역)인가
  bool _droppedBelowList() {
    final box = _placedKey.currentContext?.findRenderObject() as RenderBox?;
    final p = _pointer;
    if (box == null || !box.hasSize || p == null) return false;
    return p.dy > box.localToGlobal(Offset(0, box.size.height)).dy;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    final placed = st.dashboardWidgets
        .where((k) => dashboardWidgetCatalog.containsKey(k))
        .toList();
    final unplaced = dashboardWidgetCatalog.keys.where((k) {
      if (placed.contains(k)) return false;
      if (_filter == 'all') return true;
      return dashboardWidgetCatalog[k]!.pageKey.key == _filter;
    }).toList();

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text('대시보드 설정'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Listener(
            onPointerMove: (e) => _pointer = e.position,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                Text(
                  '배치된 위젯',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.priText,
                  ),
                ),
                const SizedBox(height: 6),
                // 순서는 왼쪽 손잡이로만 끈다. 기본 손잡이(오른쪽)는 ×와 겹쳐
                // 끈다. 목록 아래(배치되지 않은 구역)로 끌어내려 놓으면 빠진다
                // (뼈대 설계 (최신) 189행, issues_1208b AV).
                ReorderableListView.builder(
                  key: _placedKey,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: placed.length,
                  onReorderStart: (index) {
                    _draggingId = placed[index];
                    _removedByDrag = null;
                    _pointer = null;
                  },
                  onReorderEnd: (_) {
                    final id = _draggingId;
                    _draggingId = null;
                    if (id == null || !_droppedBelowList()) return;
                    _removedByDrag = id;
                    notifier.setDashboardWidgets(
                      placed.where((z) => z != id).toList(),
                    );
                  },
                  onReorder: (oldIndex, newIndex) {
                    if (_removedByDrag != null) return;
                    if (newIndex > oldIndex) newIndex -= 1;
                    final copy = [...placed];
                    final moved = copy.removeAt(oldIndex);
                    copy.insert(newIndex, moved);
                    notifier.setDashboardWidgets(copy);
                  },
                  itemBuilder: (context, idx) {
                    final id = placed[idx];
                    final item = dashboardWidgetCatalog[id]!;
                    final curPer = st.dashboardPeriods[id] ?? 'week';
                    final curCmp = DashCompare.fromKey(st.dashboardCompare[id]);
                    return Container(
                      key: ValueKey(id),
                      decoration: BoxDecoration(
                        color: c.bg,
                        border: Border(bottom: BorderSide(color: c.line)),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              ReorderableDragStartListener(
                                key: ValueKey('dash_grip_$id'),
                                index: idx,
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.grab,
                                  child: SizedBox(
                                    width: 26,
                                    height: 40,
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Icon(
                                        LucideIcons.gripVertical,
                                        size: 18,
                                        color: c.mute,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: c.ink,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${item.pageLabel} · ${item.spanColumns == 2 ? '2×1' : '1×1'}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.mute,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: '${item.name} 빼기',
                                icon: const Icon(LucideIcons.x, size: 18),
                                onPressed: () {
                                  notifier.setDashboardWidgets(
                                    placed.where((z) => z != id).toList(),
                                  );
                                },
                              ),
                            ],
                          ),
                          // 기간형(분석) 위젯: 기간과 비교 대상(issues_1208 S-4)
                          if (item.hasPeriodOption)
                            Padding(
                              padding: const EdgeInsets.only(left: 26),
                              child: ChipRow(
                                key: ValueKey('dash_period_row_$id'),
                                spacing: 6,
                                children: [
                                  for (final (k, label) in const [
                                    ('7d', '7일'),
                                    ('week', '주'),
                                    ('month', '월'),
                                  ])
                                    ChoiceChip(
                                      key: ValueKey('dash_period_${id}_$k'),
                                      visualDensity: VisualDensity.compact,
                                      label: Text(label, maxLines: 1),
                                      selected: curPer == k,
                                      onSelected: (_) => notifier
                                          .setDashboardWidgetPeriod(id, k),
                                    ),
                                ],
                              ),
                            ),
                          if (item.hasPeriodOption)
                            Padding(
                              padding: const EdgeInsets.only(left: 26, top: 2),
                              child: ChipRow(
                                key: ValueKey('dash_compare_row_$id'),
                                spacing: 6,
                                children: [
                                  for (final cmp in DashCompare.values)
                                    ChoiceChip(
                                      key: ValueKey(
                                        'dash_compare_${id}_${cmp.key}',
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      label: Text(cmp.label, maxLines: 1),
                                      selected: curCmp == cmp,
                                      onSelected: (_) => notifier
                                          .setDashboardWidgetCompare(id, cmp),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  '배치되지 않은 위젯',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.priText,
                  ),
                ),
                const SizedBox(height: 8),
                ChipRow(
                  spacing: 6,
                  children: [
                    for (final chip in const [
                      ('all', '전체'),
                      ('tracker', '트래커'),
                      ('planner', '플래너'),
                      ('reminder', '리마인더'),
                      ('analysis', '분석'),
                    ])
                      ChoiceChip(
                        label: Text(chip.$2),
                        selected: _filter == chip.$1,
                        onSelected: (_) => setState(() => _filter = chip.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (unplaced.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '이 분류에 남은 위젯이 없어요.',
                      style: TextStyle(fontSize: 13, color: c.mute),
                    ),
                  )
                else
                  for (final id in unplaced)
                    Container(
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: c.line)),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dashboardWidgetCatalog[id]!.name,
                                  style: TextStyle(fontSize: 14, color: c.ink),
                                ),
                                Text(
                                  '${dashboardWidgetCatalog[id]!.pageLabel} · ${dashboardWidgetCatalog[id]!.spanColumns == 2 ? '2×1' : '1×1'}',
                                  style: TextStyle(fontSize: 12, color: c.mute),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: '넣기',
                            icon: Icon(LucideIcons.plus, color: c.priText),
                            onPressed: () =>
                                notifier.setDashboardWidgets([...placed, id]),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 계획 세우기 권유 문구: 다음 주에 계획이 없는 영역
String _planNudge(AppState st) {
  final from = st.weekStartOf(st.todayIndex) + 7;
  final empty = areasWithoutPlan(st, from, from + 6);
  if (st.areaRootsAt(from).isEmpty) return '다음 주에 계획을 세울 영역이 없어요.';
  if (empty.isEmpty) return '다음 주 모든 영역에 계획이 있어요.';
  return '다음 주 ${empty.map((r) => r.name).join('·')} 영역에 계획이 없어요.';
}
