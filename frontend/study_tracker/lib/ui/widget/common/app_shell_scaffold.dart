import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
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
    if (st.mainTab == .tracker && st.trackerSubTab != .timer) return true;
    if (st.mainTab == .planner && st.plannerSubTab != .calendar) return true;
    if (st.mainTab == .analysis && st.analysisSubTab != .views) return true;
    return false;
  }

  void _handleBack(AppState st) {
    final n = ref.read(appStateProvider.notifier);
    if (st.mainTab == .tracker) {
      n.setTrackerSubTab(.timer);
    } else if (st.mainTab == .planner) {
      n.setPlannerSubTab(.calendar);
    } else if (st.mainTab == .analysis) {
      n.setAnalysisSubTab(.views);
    }
  }

  String _appBarTitle(AppState st) => switch (st.mainTab) {
    .dash => '대시보드',
    .tracker => switch (st.trackerSubTab) {
      .timer => '트래커',
      .exam => '시험 타이머',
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
        (st.trackerSubTab == .timer ||
            (st.trackerSubTab == .exam && st.activeExamRun != null));

    if (showFullscreenTimer) {
      return const FullscreenTimerOverlay();
    }

    final avatarText = st.user.isGuest
        ? 'G'
        : (st.user.nickname.isNotEmpty
              ? st.user.nickname.characters.first.toUpperCase()
              : 'U');

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 1) 상단 공통 AppBar
                Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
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
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                _appBarTitle(st),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            if (st.mainTab == .planner &&
                                st.plannerSubTab == .calendar) ...[
                              const SizedBox(width: 8),
                              Text(
                                '2025 ~ 2029',
                                style: TextStyle(fontSize: 13, color: c.mute),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // 개발/테스트용 시간 배속 토글 (실제 / ×60)
                      if (!isPhone)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              st.timeSpeedMultiplier == 1 ? '1×' : '60×',
                              style: const TextStyle(fontSize: 11),
                            ),
                            tooltip: '타이머 테스트 배속 전환',
                            onPressed: () => notifier.setTimeSpeedMultiplier(
                              st.timeSpeedMultiplier == 1 ? 60 : 1,
                            ),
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
                              color: st.user.isGuest ? c.mute : c.pri,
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

                // 2) 폰 세로에서 플래너 / 분석 서브 페이지 전환용 상단 미니 내비
                if (isPhone && st.mainTab == .planner)
                  _buildPhonePlannerTabs(c, st, notifier),
                if (isPhone && st.mainTab == .analysis)
                  _buildPhoneAnalysisTabs(c, st, notifier),

                // 3) 본문 (태블릿·가로: 좌측 StartDrawer/Rail + 우측 콘텐츠)
                Expanded(
                  child: Row(
                    children: [
                      if (!isPhone) _buildTabletSideNav(context, c, st, notifier),
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: BodyWidthProvider(
                                child: _buildMainBody(st),
                              ),
                            ),
                            // 모든 화면 우측 하단 동그라미 '?' 도움말 버튼
                            Positioned(
                              right: 14,
                              bottom: 14,
                              child: Material(
                                color: c.bg,
                                shape: CircleBorder(
                                  side: BorderSide(color: c.line, width: 1.5),
                                ),
                                elevation: 1,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => showScreenHelpSheet(
                                    context,
                                    _helpKey(st),
                                  ),
                                  child: SizedBox(
                                    width: 34,
                                    height: 34,
                                    child: Center(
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
                if (isPhone) _buildPhoneBottomNav(c, st, notifier),
              ],
            ),

            // 5) 우측 End Drawer 오버레이 (열면 햄버거와 같은 자리에 닫기 › 배치)
            if (_endDrawerOpen) _buildEndDrawerOverlay(context, c, st, notifier),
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

  Widget _buildPhonePlannerTabs(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final sub in PlannerSubTab.values)
            Expanded(
              child: InkWell(
                onTap: () => notifier.setPlannerSubTab(sub),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      sub.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: st.plannerSubTab == sub ? c.pri : c.mute,
                      ),
                    ),
                    if (st.plannerSubTab == sub)
                      Positioned(
                        bottom: 0,
                        width: 48,
                        height: 3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.pri,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(3),
                            ),
                          ),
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

  Widget _buildPhoneAnalysisTabs(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final sub in AnalysisSubTab.values)
            Expanded(
              child: InkWell(
                onTap: () => notifier.setAnalysisSubTab(sub),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      sub.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: st.analysisSubTab == sub ? c.pri : c.mute,
                      ),
                    ),
                    if (st.analysisSubTab == sub)
                      Positioned(
                        bottom: 0,
                        width: 48,
                        height: 3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.pri,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(3),
                            ),
                          ),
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

  /// ver.1.0.1 태블릿 StartDrawer ↔ Rail:
  /// 접기 아이콘과 메뉴 아이콘이 두 상태에서 동일한 가로 위치(좌측 8dp + 44dp 폭 중앙 = 30dp 중심)와 크기·색을 유지
  Widget _buildTabletSideNav(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
  ) {
    final collapsed = st.railCollapsed;
    final width = collapsed ? 60.0 : 236.0;

    return Container(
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
                onPressed: notifier.toggleRailCollapsed,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final (tab, icon) in _navItems) ...[
                  _buildDrawerRow(
                    c: c,
                    collapsed: collapsed,
                    selected: st.mainTab == tab,
                    icon: icon,
                    label: tab.label,
                    hasSubToggle:
                        tab == .tracker || tab == .planner || tab == .analysis,
                    isExpanded: _expandedDrawerSections.contains(tab),
                    onTap: () => notifier.selectMainTab(tab),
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
                          onTap: () => notifier.navigateTo(
                            mainTab: .tracker,
                            trackerSub: sub,
                          ),
                        ),
                    if (tab == .planner)
                      for (final sub in PlannerSubTab.values)
                        _buildSubRow(
                          c: c,
                          label: sub.label,
                          selected:
                              st.mainTab == .planner && st.plannerSubTab == sub,
                          onTap: () => notifier.navigateTo(
                            mainTab: .planner,
                            plannerSub: sub,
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
                          onTap: () => notifier.navigateTo(
                            mainTab: .analysis,
                            analysisSub: sub,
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
              context.push(AppPage.settings.path);
            },
          ),
        ],
      ),
    );
  }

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
                  color: selected ? c.priC : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? c.pri : c.ink,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: selected ? c.priC : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Center(
                  child: Icon(
                    icon,
                    size: 22,
                    color: selected ? c.pri : c.ink,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? c.pri : c.ink,
                  ),
                ),
              ),
              if (hasSubToggle)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggleExpand,
                  icon: Icon(
                    isExpanded
                        ? LucideIcons.chevronDown
                        : LucideIcons.chevronRight,
                    size: 18,
                    color: c.mute,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubRow({
    required AppColors c,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.only(left: 48, right: 14),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: selected
                ? c.priC.withValues(alpha: 0.55)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? c.pri : c.mute,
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
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final (tab, icon) in _navItems)
            Expanded(
              child: InkWell(
                onTap: () => notifier.selectMainTab(tab),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: st.mainTab == tab ? c.priC : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(
                        icon,
                        size: 21,
                        color: st.mainTab == tab ? c.pri : c.mute,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tab.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: st.mainTab == tab
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: st.mainTab == tab ? c.ink : c.mute,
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

  /// ver.1.0.1 End Drawer:
  /// - 햄버거와 같은 자리에 닫기(›) 아이콘 배치
  /// - 무동작 구역 제목 없이 모든 페이지 + 서브페이지 토글 나열 후 구분선 아래 설정(톱니)과 튜토리얼 다시 보기(물음표) 배치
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
                              notifier.selectMainTab(tab);
                            },
                            child: Container(
                              height: 46,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: st.mainTab == tab
                                    ? c.priC
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    icon,
                                    size: 22,
                                    color: st.mainTab == tab ? c.pri : c.ink,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    tab.label,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: st.mainTab == tab
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: st.mainTab == tab ? c.pri : c.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (tab == .tracker)
                            for (final sub in TrackerSubTab.values)
                              _buildEndDrawerSubItem(c, sub.label, () {
                                setState(() => _endDrawerOpen = false);
                                notifier.navigateTo(
                                  mainTab: .tracker,
                                  trackerSub: sub,
                                );
                              }),
                          if (tab == .planner)
                            for (final sub in PlannerSubTab.values)
                              _buildEndDrawerSubItem(c, sub.label, () {
                                setState(() => _endDrawerOpen = false);
                                notifier.navigateTo(
                                  mainTab: .planner,
                                  plannerSub: sub,
                                );
                              }),
                          if (tab == .reminder)
                            for (final sub in const [
                              ReminderBranch.routine,
                              ReminderBranch.review,
                              ReminderBranch.todo,
                            ])
                              _buildEndDrawerSubItem(c, sub.label, () {
                                setState(() => _endDrawerOpen = false);
                                notifier.navigateTo(
                                  mainTab: .reminder,
                                  reminderBranch: sub,
                                );
                              }),
                          if (tab == .analysis)
                            for (final sub in AnalysisSubTab.values)
                              _buildEndDrawerSubItem(c, sub.label, () {
                                setState(() => _endDrawerOpen = false);
                                notifier.navigateTo(
                                  mainTab: .analysis,
                                  analysisSub: sub,
                                );
                              }),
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
                            context.push(AppPage.settings.path);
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
                            context.push(AppPage.onboarding.path);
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
                                  '튜토리얼 다시 보기',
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

  Widget _buildEndDrawerSubItem(
    AppColors c,
    String label,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.only(left: 50, right: 14),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: TextStyle(fontSize: 14, color: c.mute),
        ),
      ),
    );
  }
}
