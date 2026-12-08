import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import 'nav_tab_bar.dart';
import 'tracker_block_message.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/inbox.dart';
import '../../pages/analysis/analysis_page.dart';
import '../../pages/dashboard/dashboard_page.dart';
import '../../pages/planner/planner_page.dart';
import '../../pages/reminder/reminder_page.dart';
import '../../pages/tracker/tracker_page.dart';
import 'help_sheet.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _endDrawerOpen = false;
  final Set<MainNavTab> _expandedDrawerSections = {
    .tracker,
    .planner,
    .analysis,
  };

  static const _navItems = <(MainNavTab, IconData)>[
    (.dash, LucideIcons.layoutDashboard),
    (.tracker, LucideIcons.timer),
    (.planner, LucideIcons.calendar),
    (.reminder, LucideIcons.bell),
    (.analysis, LucideIcons.chartColumn),
  ];

  bool _isSubPage(AppState st) {
    // 트래커: 포모도로·스톱워치·시험은 첫 화면(같은 골격), 기록만 하위 페이지
    if (st.mainTab == .tracker && st.trackerSubTab == .log) return true;
    if (st.mainTab == .planner && st.plannerSubTab != .calendar) return true;
    if (st.mainTab == .analysis && st.analysisSubTab != .views) return true;
    return false;
  }

  void _handleBack(AppState st) {
    final n = ref.read(appStateProvider.notifier);
    if (st.mainTab == .tracker) {
      // 트래커의 하위 페이지는 기록뿐: 측정 칸(없으면 보던 칸)으로
      n.leaveTrackerLog();
    } else if (st.mainTab == .planner) {
      n.setPlannerSubTab(.calendar);
    } else if (st.mainTab == .analysis) {
      n.setAnalysisSubTab(.views);
    }
  }

  String _appBarTitle(AppState st) => switch (st.mainTab) {
    .dash => '대시보드',
    .tracker => switch (st.trackerSubTab) {
      .pomo || .stopwatch || .exam => '트래커',
      .log => '트래커 기록',
    },
    .planner => switch (st.plannerSubTab) {
      .calendar => '플래너',
      .areas => '영역 관리',
      .templates => '기간 템플릿',
    },
    .reminder => '리마인더',
    .analysis => switch (st.analysisSubTab) {
      .views => '분석',
      .graph => '그래프 뷰',
      .retro => '회고',
    },
  };

  String _helpKey(AppState st) => switch (st.mainTab) {
    .dash => 'dash',
    .tracker => st.trackerSubTab.key,
    .planner => st.plannerSubTab.key,
    .reminder => 'reminder',
    .analysis => 'analysis',
  };

  @override
  Widget build(BuildContext context) {
    // 시험 중에는 뒤로가기(안드로이드·웹)로도 트래커를 벗어나지 않는다(J-5)
    final block = ref.watch(appStateProvider.select((s) => s.leaveBlock));
    return PopScope(
      canPop: block == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && block != null) context.showLeaveBlocked(block);
      },
      child: _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final isPhone = context.windowSize.isCompact;

    // 회고 편집 중이면 전용 커스텀 입력 화면을 전체 표시
    if (st.editingRetroDraft != null) {
      return const RetroEditScreen();
    }

    // 전체 화면 타이머 모드 (앱바, 내비, 상태표시줄 덮기)
    final showFullscreenTimer =
        st.isTimerFullscreen &&
        st.mainTab == .tracker &&
        (st.trackerSubTab.isTimer ||
            (st.trackerSubTab == .exam && st.activeExamRun != null));

    if (showFullscreenTimer) {
      return const FullscreenTimerOverlay();
    }

    final avatarText = st.user.isGuest
        ? 'G'
        : (st.user.nickname.isNotEmpty
              ? st.user.nickname.characters.first.toUpperCase()
              : 'U');

    // 안전 영역: 위만 SafeArea로 비우고, 좌우·아래는 화면 끝까지 그린다.
    // 인셋은 누르는 요소(앱 바 버튼, 레일·서랍, 하단 내비)만 피한다.
    final inset = MediaQuery.paddingOf(context);
    final showSideNav = !isPhone;
    // 본문에는 아직 피하지 않은 인셋만 넘긴다(목록 마지막 여백, 떠 있는 버튼용).
    final bodyMq = MediaQuery.of(context).copyWith(
      padding: EdgeInsets.only(
        left: showSideNav ? 0 : inset.left,
        right: inset.right,
        bottom: isPhone ? 0 : inset.bottom,
      ),
    );

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                // 1) 상단 공통 AppBar
                Container(
                  height: 56,
                  padding: EdgeInsets.only(
                    left: 6 + inset.left,
                    right: 6 + inset.right,
                  ),
                  decoration: BoxDecoration(
                    color: c.bg,
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      if (_isSubPage(st))
                        IconButton(
                          tooltip: '뒤로',
                          icon: const Icon(LucideIcons.chevronLeft),
                          onPressed: () => _handleBack(st),
                        )
                      else
                        const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _appBarTitle(st),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // 오른쪽: 도움말 · 알림 · 프로필 · 전체 메뉴
                      IconButton(
                        tooltip: '도움말',
                        onPressed: () =>
                            showScreenHelpSheet(context, _helpKey(st)),
                        icon: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: c.line, width: 1.5),
                          ),
                          child: Text(
                            '?',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: c.mute,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '알림',
                        onPressed: () =>
                            context.push(AppPage.notifications.path),
                        icon: Badge(
                          // ∞ 보기 처리할 것 개수와 같은 진한 회색
                          backgroundColor: c.mute,
                          textColor: c.bg,
                          isLabelVisible: st.inboxCount > 0,
                          label: Text(badgeText(st.inboxCount)),
                          child: const Icon(LucideIcons.bell),
                        ),
                      ),
                      IconButton(
                        tooltip: '프로필',
                        onPressed: () => context.push(AppPage.profile.path),
                        icon: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: st.user.isGuest ? c.surf2 : c.priC,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            avatarText,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: st.user.isGuest ? c.mute : c.priText,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '전체 메뉴',
                        icon: const Icon(LucideIcons.menu),
                        onPressed: () => setState(() => _endDrawerOpen = true),
                      ),
                    ],
                  ),
                ),

                // 2) 폰 세로에서 트래커 / 플래너 / 분석 서브 페이지 전환용 상단 미니 내비
                if (isPhone && st.mainTab == .tracker)
                  _buildPhoneTrackerTabs(c, st, notifier),
                if (isPhone && st.mainTab == .planner)
                  _buildPhonePlannerTabs(c, st, notifier),
                if (isPhone && st.mainTab == .analysis)
                  _buildPhoneAnalysisTabs(c, st, notifier),

                // 3) 본문 (태블릿·가로: 좌측 StartDrawer/Rail + 우측 콘텐츠)
                Expanded(
                  child: Row(
                    children: [
                      if (showSideNav)
                        // 레일·서랍은 왼쪽 인셋을 피하고, 그 자리 배경만 채운다
                        ColoredBox(
                          color: c.bg,
                          child: Padding(
                            padding: EdgeInsets.only(left: inset.left),
                            child: _buildTabletSideNav(
                              context,
                              c,
                              st,
                              notifier,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: MediaQuery(
                                data: bodyMq,
                                child: BodyWidthProvider(
                                  child: _buildMainBody(st),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 4) 폰 세로 하단 내비게이션
                if (isPhone)
                  ColoredBox(
                    color: c.surf,
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: inset.left,
                        right: inset.right,
                        bottom: inset.bottom,
                      ),
                      child: _buildPhoneBottomNav(c, st, notifier),
                    ),
                  ),
              ],
            ),

            // 5) 우측 End Drawer 오버레이 (열면 햄버거와 같은 자리에 닫기 › 배치)
            if (_endDrawerOpen)
              _buildEndDrawerOverlay(context, c, st, notifier),
          ],
        ),
      ),
    );
  }

  Widget _buildMainBody(AppState st) => switch (st.mainTab) {
    .dash => const DashboardPage(),
    .tracker => const TrackerPage(),
    .planner => const PlannerPage(),
    .reminder => const ReminderPage(),
    .analysis => const AnalysisPage(),
  };

  /// 트래커 밖으로 옮기려다 막혔으면 이유를 알린다(issues_1208 J-5)
  void _notifyLeave(LeaveBlock? block) {
    if (block != null) context.showLeaveBlocked(block);
  }

  /// 전체 메뉴에서 다른 페이지 열기. 내비게이션으로 나갈 수 없으면
  /// ([AppState.leaveBlock]) 열지 않고 이유를 알린다.
  void _pushPage(AppPage page) {
    final block = ref.read(appStateProvider).leaveBlock;
    if (block != null) {
      context.showLeaveBlocked(block);
      return;
    }
    context.push(page.path);
  }

  /// 트래커 칸 열기(서랍·캡슐 공통). 막히면 이유를 알린다.
  void _openTrackerSub(TrackerSubTab sub) {
    final block = ref.read(appStateProvider).trackerNavBlock(sub);
    if (block != null) {
      context.showTrackerBlocked(block);
      return;
    }
    ref
        .read(appStateProvider.notifier)
        .navigateTo(mainTab: .tracker, trackerSub: sub);
  }

  static IconData trackerSubIcon(TrackerSubTab sub) => switch (sub) {
    .pomo => LucideIcons.clock,
    .stopwatch => LucideIcons.timer,
    .exam => LucideIcons.clipboardClock,
    .log => LucideIcons.history,
  };

  static IconData plannerSubIcon(PlannerSubTab sub) => switch (sub) {
    .calendar => LucideIcons.calendarDays,
    .areas => LucideIcons.network,
    .templates => LucideIcons.calendarRange,
  };

  static IconData analysisSubIcon(AnalysisSubTab sub) => switch (sub) {
    .views => LucideIcons.chartNoAxesColumn,
    .graph => LucideIcons.share2,
    .retro => LucideIcons.notebookPen,
  };

  Widget _buildPhoneTrackerTabs(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return NavCapsuleBar(
      items: [
        for (final sub in TrackerSubTab.values)
          NavTabItem(
            icon: trackerSubIcon(sub),
            label: sub.label,
            selected: st.trackerSubTab == sub,
            onTap: () => _openTrackerSub(sub),
          ),
      ],
    );
  }

  Widget _buildPhonePlannerTabs(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return NavCapsuleBar(
      items: [
        for (final sub in PlannerSubTab.values)
          NavTabItem(
            icon: plannerSubIcon(sub),
            label: sub.label,
            selected: st.plannerSubTab == sub,
            onTap: () => notifier.setPlannerSubTab(sub),
          ),
      ],
    );
  }

  Widget _buildPhoneAnalysisTabs(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return NavCapsuleBar(
      items: [
        for (final sub in AnalysisSubTab.values)
          NavTabItem(
            icon: analysisSubIcon(sub),
            label: sub.label,
            selected: st.analysisSubTab == sub,
            onTap: () => notifier.setAnalysisSubTab(sub),
          ),
      ],
    );
  }

  /// ver.1.0.1 태블릿 StartDrawer ↔ Rail:
  /// 접기 아이콘과 메뉴 아이콘이 두 상태에서 동일한 가로 위치(좌측 8dp + 44dp 폭 중앙 = 30dp 중심)와 크기·색을 유지
  Widget _buildTabletSideNav(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    final collapsed = context.isHeightCompact
        ? st.railCollapsedCompact
        : st.railCollapsed;
    // 가로 폰(heightCompact): 펼친 서랍은 가장 긴 줄 + 스페이스 한 칸만큼만
    final fit = !collapsed && context.isHeightCompact
        ? _fitDrawer(context)
        : null;
    final width = collapsed ? 60.0 : (fit ?? 236.0);

    return Container(
      key: const ValueKey('side_nav'),
      width: width,
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(right: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 4),
            child: SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                tooltip: collapsed ? '메뉴 펼치기' : '메뉴 접기',
                icon: Icon(LucideIcons.panelLeft, size: 20, color: c.mute),
                onPressed: () => notifier.toggleRailCollapsed(
                  compact: context.isHeightCompact,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              // 아래 인셋(제스처 바)에 마지막 줄이 걸리지 않게
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                for (final (tab, icon) in _navItems) ...[
                  _buildDrawerRow(
                    c: c,
                    collapsed: collapsed,
                    selected: st.mainTab == tab,
                    icon: icon,
                    label: tab.label,
                    hasSubToggle: _hasSubMenu(tab),
                    isExpanded: _expandedDrawerSections.contains(tab),
                    onTap: () => _notifyLeave(notifier.selectMainTab(tab)),
                    onToggleExpand: () {
                      setState(() {
                        if (_expandedDrawerSections.contains(tab)) {
                          _expandedDrawerSections.remove(tab);
                        } else {
                          _expandedDrawerSections.add(tab);
                        }
                      });
                    },
                  ),
                  if (!collapsed && _expandedDrawerSections.contains(tab)) ...[
                    if (tab == .tracker)
                      for (final sub in TrackerSubTab.values)
                        _buildSubRow(
                          c: c,
                          label: sub.label,
                          selected:
                              st.mainTab == .tracker && st.trackerSubTab == sub,
                          onTap: () => _openTrackerSub(sub),
                        ),
                    if (tab == .planner)
                      for (final sub in PlannerSubTab.values)
                        _buildSubRow(
                          c: c,
                          label: sub.label,
                          selected:
                              st.mainTab == .planner && st.plannerSubTab == sub,
                          onTap: () => _notifyLeave(
                            notifier.navigateTo(
                              mainTab: .planner,
                              plannerSub: sub,
                            ),
                          ),
                        ),
                    if (tab == .analysis)
                      for (final sub in AnalysisSubTab.values)
                        _buildSubRow(
                          c: c,
                          label: sub.label,
                          selected:
                              st.mainTab == .analysis &&
                              st.analysisSubTab == sub,
                          onTap: () => _notifyLeave(
                            notifier.navigateTo(
                              mainTab: .analysis,
                              analysisSub: sub,
                            ),
                          ),
                        ),
                  ],
                ],
              ],
            ),
          ),
          _buildDrawerRow(
            c: c,
            collapsed: collapsed,
            selected: false,
            icon: LucideIcons.settings,
            label: '설정',
            hasSubToggle: false,
            isExpanded: false,
            onTap: () {
              notifier.setSettingsAnchor(null);
              _pushPage(AppPage.settings);
            },
          ),
        ],
      ),
    );
  }

  // 서랍 줄 치수(가로 폰 폭 계산과 같이 쓴다)
  static const _rowOuterPad = 8.0; // 선택 배경과 서랍 가장자리 사이
  static const _rowIconW = 44.0;
  static const _rowIconGap = 4.0;
  static const _rowChevronW = 40.0;
  static const _rowLabelSize = 15.0;
  static const _subRowIndent = 48.0;

  /// 하위 줄 선택 표시(글자를 감싼 알약) 좌우 여백. 글자는 들여쓰기 끝(56)에 그대로.
  static const _subPillPad = 6.0;
  static const _subRowLabelSize = 14.0;

  /// 가로 폰 서랍 폭: 메뉴·하위 메뉴 모든 줄의 이름 폭(선택 시 굵기, 실제 글자
  /// 배율)에 스페이스 한 칸을 더해 가장 긴 줄에 맞춘다. 하위 메뉴는 펼치고
  /// 접어도 폭이 안 바뀌게 보이든 말든 다 잰다. 하위 줄은 글자 뒤에 선택 알약
  /// 여백(6, 배율 1.0·1.3의 스페이스보다 넓음)이 붙는다.
  static double _fitDrawer(BuildContext context) {
    // 셸 context는 Scaffold 위라 DefaultTextStyle이 아직 기본값이다. 서랍 글자는
    // Material이 까는 bodyMedium 위에 그려지므로 그것으로 잰다.
    final base =
        Theme.of(context).textTheme.bodyMedium ??
        DefaultTextStyle.of(context).style;
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    double measure(String text, double size) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: base.merge(
            TextStyle(fontSize: size, fontWeight: FontWeight.w600),
          ),
        ),
        textDirection: dir,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = tp.width;
      tp.dispose();
      return w;
    }

    final mainSpace = measure(' ', _rowLabelSize);
    var width = 0.0;
    for (final (tab, _) in _navItems) {
      final chevron = _hasSubMenu(tab) ? _rowChevronW : 0.0;
      width = math.max(
        width,
        _rowOuterPad * 2 +
            _rowIconW +
            _rowIconGap +
            measure(tab.label, _rowLabelSize) +
            mainSpace +
            chevron,
      );
    }
    width = math.max(
      width,
      _rowOuterPad * 2 +
          _rowIconW +
          _rowIconGap +
          measure('설정', _rowLabelSize) +
          mainSpace,
    );
    for (final label in [
      for (final v in TrackerSubTab.values) v.label,
      for (final v in PlannerSubTab.values) v.label,
      for (final v in AnalysisSubTab.values) v.label,
    ]) {
      width = math.max(
        width,
        _rowOuterPad * 2 +
            _subRowIndent +
            measure(label, _subRowLabelSize) +
            _subPillPad,
      );
    }
    // 서랍 오른쪽 테두리 1
    return (width + 1).ceilToDouble();
  }

  static bool _hasSubMenu(MainNavTab tab) =>
      tab == .tracker || tab == .planner || tab == .analysis;

  Widget _buildDrawerRow({
    required AppColors c,
    required bool collapsed,
    required bool selected,
    required IconData icon,
    required String label,
    required bool hasSubToggle,
    required bool isExpanded,
    required VoidCallback onTap,
    VoidCallback? onToggleExpand,
  }) {
    if (collapsed) {
      return SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Container(
                width: 44,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? c.pri : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 22, color: selected ? c.onPri : c.ink),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _rowOuterPad),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: selected ? c.pri : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              SizedBox(
                width: _rowIconW,
                child: Center(
                  child: Icon(
                    icon,
                    size: 22,
                    color: selected ? c.onPri : c.ink,
                  ),
                ),
              ),
              const SizedBox(width: _rowIconGap),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: _rowLabelSize,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? c.onPri : c.ink,
                  ),
                ),
              ),
              if (hasSubToggle)
                SizedBox(
                  width: _rowChevronW,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleExpand,
                    icon: Icon(
                      isExpanded
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: 18,
                      color: selected ? c.onPri : c.mute,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 하위 메뉴 줄. 선택 표시는 글자를 감싼 알약만 칠하고 들여쓰기 빈자리는 칠하지
  /// 않아 안쪽 항목임이 드러난다. 누르는 범위는 줄 전체, 물결은 알약 안에만.
  Widget _buildSubRow({
    required AppColors c,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _rowOuterPad),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 38,
          child: Padding(
            padding: const EdgeInsets.only(left: _subRowIndent - _subPillPad),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Material(
                key: ValueKey('sub_row_pill_$label'),
                color: selected ? c.pri : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onTap,
                  // alignment를 준 Container는 폭을 꽉 채우므로 Align(widthFactor: 1)로 글자 폭만
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(
                      horizontal: _subPillPad,
                    ),
                    child: Align(
                      widthFactor: 1,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: _subRowLabelSize,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: selected ? c.onPri : c.mute,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneBottomNav(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return NavTabBar(
      height: 72,
      iconSize: 22,
      labelSize: 11.5,
      background: c.surf,
      topBorder: true,
      items: [
        for (final (tab, icon) in _navItems)
          NavTabItem(
            icon: icon,
            label: tab.label,
            selected: st.mainTab == tab,
            onTap: () => _notifyLeave(notifier.selectMainTab(tab)),
          ),
      ],
    );
  }

  /// ver.1.0.1 End Drawer:
  /// - 햄버거와 같은 자리에 닫기(›) 아이콘 배치
  /// - 무동작 구역 제목 없이 모든 페이지 + 서브페이지 토글 나열 후 구분선 아래 설정(톱니)과 나에게 맞추기(물음표) 배치
  Widget _buildEndDrawerOverlay(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return Positioned.fill(
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => setState(() => _endDrawerOpen = false),
            child: Container(color: Colors.black.withValues(alpha: 0.42)),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: (context.screenWidth * 0.86).clamp(260.0, 320.0),
              height: double.infinity,
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 30,
                    offset: const Offset(-8, 0),
                  ),
                ],
              ),
              // 오른쪽·아래 인셋은 서랍 안 누르는 요소만 피한다
              padding: EdgeInsets.only(
                right: MediaQuery.paddingOf(context).right,
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                children: [
                  // 햄버거와 정확히 같은 높이·우측 위치에 닫기(›) 버튼 배치
                  SizedBox(
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          tooltip: '전체 메뉴 닫기',
                          icon: const Icon(LucideIcons.chevronRight),
                          onPressed: () =>
                              setState(() => _endDrawerOpen = false),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                      children: [
                        for (final (tab, icon) in _navItems) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              setState(() => _endDrawerOpen = false);
                              _notifyLeave(notifier.selectMainTab(tab));
                            },
                            child: Container(
                              height: 46,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: st.mainTab == tab
                                    ? c.pri
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    icon,
                                    size: 22,
                                    color: st.mainTab == tab ? c.onPri : c.ink,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    tab.label,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: st.mainTab == tab
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: st.mainTab == tab
                                          ? c.onPri
                                          : c.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (tab == .tracker)
                            for (final sub in TrackerSubTab.values)
                              _buildEndDrawerSubItem(
                                c,
                                sub.label,
                                selected:
                                    st.mainTab == .tracker &&
                                    st.trackerSubTab == sub,
                                () {
                                  setState(() => _endDrawerOpen = false);
                                  _openTrackerSub(sub);
                                },
                              ),
                          if (tab == .planner)
                            for (final sub in PlannerSubTab.values)
                              _buildEndDrawerSubItem(
                                c,
                                sub.label,
                                selected:
                                    st.mainTab == .planner &&
                                    st.plannerSubTab == sub,
                                () {
                                  setState(() => _endDrawerOpen = false);
                                  _notifyLeave(
                                    notifier.navigateTo(
                                      mainTab: .planner,
                                      plannerSub: sub,
                                    ),
                                  );
                                },
                              ),
                          if (tab == .reminder)
                            for (final sub in const [
                              ReminderBranch.routine,
                              ReminderBranch.review,
                              ReminderBranch.todo,
                            ])
                              _buildEndDrawerSubItem(
                                c,
                                sub.label,
                                selected:
                                    st.mainTab == .reminder &&
                                    st.reminderBranch == sub,
                                () {
                                  setState(() => _endDrawerOpen = false);
                                  _notifyLeave(
                                    notifier.navigateTo(
                                      mainTab: .reminder,
                                      reminderBranch: sub,
                                    ),
                                  );
                                },
                              ),
                          if (tab == .analysis)
                            for (final sub in AnalysisSubTab.values)
                              _buildEndDrawerSubItem(
                                c,
                                sub.label,
                                selected:
                                    st.mainTab == .analysis &&
                                    st.analysisSubTab == sub,
                                () {
                                  setState(() => _endDrawerOpen = false);
                                  _notifyLeave(
                                    notifier.navigateTo(
                                      mainTab: .analysis,
                                      analysisSub: sub,
                                    ),
                                  );
                                },
                              ),
                        ],
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Divider(color: c.line, height: 1),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            setState(() => _endDrawerOpen = false);
                            notifier.setSettingsAnchor(null);
                            _pushPage(AppPage.settings);
                          },
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.settings,
                                  size: 22,
                                  color: c.ink,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '설정',
                                  style: TextStyle(fontSize: 15, color: c.ink),
                                ),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            setState(() => _endDrawerOpen = false);
                            _pushPage(AppPage.onboarding);
                          },
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.circleHelp,
                                  size: 22,
                                  color: c.ink,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '나에게 맞추기',
                                  style: TextStyle(fontSize: 15, color: c.ink),
                                ),
                              ],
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
        ],
      ),
    );
  }

  /// 하위 항목: 지금 화면이면 다른 내비 선택 표시와 같이 프라임 배경 + 흰 글자
  Widget _buildEndDrawerSubItem(
    AppColors c,
    String label,
    VoidCallback onTap, {
    required bool selected,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.only(left: 50, right: 14),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: selected ? c.pri : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? c.onPri : c.mute,
          ),
        ),
      ),
    );
  }
}
