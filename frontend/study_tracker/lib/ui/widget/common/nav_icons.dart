import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/enum/app_enums.dart';

/// 내비 아이콘(셸·대시보드·나에게 맞추기가 같이 쓴다)
IconData mainTabIcon(MainNavTab tab) => switch (tab) {
  .dash => LucideIcons.layoutDashboard,
  .tracker => LucideIcons.timer,
  .planner => LucideIcons.calendar,
  .reminder => LucideIcons.bell,
  .analysis => LucideIcons.chartColumn,
};

IconData trackerSubIcon(TrackerSubTab sub) => switch (sub) {
  .pomo => LucideIcons.clock,
  .stopwatch => LucideIcons.timer,
  .exam => LucideIcons.clipboardClock,
  .log => LucideIcons.history,
};

IconData plannerSubIcon(PlannerSubTab sub) => switch (sub) {
  .calendar => LucideIcons.calendarDays,
  .areas => LucideIcons.network,
  .templates => LucideIcons.calendarRange,
};

IconData analysisSubIcon(AnalysisSubTab sub) => switch (sub) {
  .views => LucideIcons.chartNoAxesColumn,
  .graph => LucideIcons.share2,
  .retro => LucideIcons.notebookPen,
};
