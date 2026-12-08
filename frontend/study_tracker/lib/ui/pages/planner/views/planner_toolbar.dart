import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/router/app_page.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../widget/common/coachmark.dart';

/// 플래너 툴바(issues_1208 P): 왼쪽 [보기] 버튼(∞ / 캘린더 / 간트)과 그와
/// 따로인 [연 월 주 일] 단위 전환, 오른쪽 디자인 설정·오늘·모드 버튼.
/// 날짜·기간 글자는 넣지 않는다(아래 보기 줄, H-3).
class PlannerToolbar extends ConsumerWidget {
  const PlannerToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final m = _ToolbarMetrics.of(context.bodyWindowSize);

    final modeIcon = switch (st.plannerInputMode) {
      .view => LucideIcons.lock,
      .planEdit => LucideIcons.lockOpen,
      .recordAdd => LucideIcons.penLine,
    };
    final modeColor = switch (st.plannerInputMode) {
      .view => c.mute,
      .planEdit => c.priText,
      .recordAdd => c.rec,
    };

    Widget squareButton({
      Key? key,
      required String tooltip,
      required VoidCallback onTap,
      required Widget icon,
      Color? fill,
      Color? border,
    }) => Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: m.button,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border ?? c.line, width: 1.5),
          ),
          child: icon,
        ),
      ),
    );

    return Container(
      key: const ValueKey('planner_toolbar'),
      padding: EdgeInsets.symmetric(horizontal: m.pad, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(child: _ViewButton(view: st.plannerView)),
                SizedBox(width: m.gap),
                CoachTarget(
                  id: 'inf_units',
                  child: _UnitSwitch(
                    unit: st.plannerUnit,
                    cellWidth: m.unitCell,
                    onPick: notifier.setPlannerUnit,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: m.gap),
          // 디자인 설정(트래커의 비주얼 설정 버튼과 같은 팔레트 아이콘, L-2)
          CoachTarget(
            id: 'planner_design',
            child: squareButton(
              key: const ValueKey('planner_design'),
              tooltip: '디자인 설정',
              onTap: () => context.push(AppPage.plannerDesign.path),
              icon: Icon(LucideIcons.palette, size: 19, color: c.mute),
            ),
          ),
          SizedBox(width: m.gap),
          CoachTarget(
            id: 'planner_today',
            child: squareButton(
              key: const ValueKey('planner_today'),
              tooltip: '오늘',
              onTap: () {
                notifier.jumpToToday();
                context.showAppSnackBar('오늘로 이동했어요.');
              },
              icon: Icon(LucideIcons.calendarCheck, size: 19, color: c.mute),
            ),
          ),
          SizedBox(width: m.gap),
          // 모드 순환 버튼 (보기 -> 계획 편집 -> 기록 추가) + 스낵바 알림
          CoachTarget(
            id: 'planner_mode',
            child: squareButton(
              key: const ValueKey('planner_mode'),
              tooltip: '모드: ${st.plannerInputMode.label}',
              onTap: () {
                final next = notifier.cyclePlannerInputMode();
                context.showAppSnackBar('${next.label} 모드');
              },
              fill: st.plannerInputMode == .view
                  ? c.bg
                  : modeColor.withValues(alpha: 0.14),
              border: st.plannerInputMode == .view ? c.line : modeColor,
              icon: Icon(modeIcon, size: 19, color: modeColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// 툴바 크기(창 크기 구간마다 고정)
class _ToolbarMetrics {
  const _ToolbarMetrics({
    required this.pad,
    required this.gap,
    required this.button,
    required this.unitCell,
  });

  factory _ToolbarMetrics.of(WindowSize size) => switch (size) {
    .compact => const _ToolbarMetrics(pad: 8, gap: 4, button: 38, unitCell: 26),
    .medium || .expanded => const _ToolbarMetrics(
      pad: 12,
      gap: 6,
      button: 42,
      unitCell: 32,
    ),
  };

  final double pad;
  final double gap;
  final double button;
  final double unitCell;
}

/// [보기] 버튼: 지금 보기 이름. 누르면 세 보기 목록이 펼쳐지고, 고르면 접힌다.
class _ViewButton extends ConsumerWidget {
  const _ViewButton({required this.view});

  final PlannerView view;

  static TextStyle _labelStyle(PlannerView v, Color color, bool bold) =>
      TextStyle(
        fontSize: v == .infinite ? 17 : 13,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        color: color,
        height: 1.2,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notifier = ref.read(appStateProvider.notifier);
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.bg),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 4),
        ),
      ),
      menuChildren: [
        for (final v in PlannerView.values)
          MenuItemButton(
            key: ValueKey('planner_view_${v.key}'),
            onPressed: () => notifier.setPlannerView(v),
            leadingIcon: Icon(
              LucideIcons.check,
              size: 16,
              color: v == view ? c.priText : Colors.transparent,
            ),
            child: Text(
              v.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _labelStyle(v, c.ink, v == view),
            ),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: '보기',
        child: InkWell(
          key: const ValueKey('planner_view_button'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => menu.isOpen ? menu.close() : menu.open(),
          child: Container(
            height: 34,
            padding: const EdgeInsets.only(left: 9, right: 5),
            decoration: BoxDecoration(
              color: c.ink,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    view.label,
                    key: const ValueKey('planner_view_label'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _labelStyle(view, c.bg, true),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  menu.isOpen ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: 14,
                  color: c.bg,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// [연 월 주 일] 단위 전환. 세 보기가 모두 쓰고, 단위는 보기마다 따로 기억한다.
class _UnitSwitch extends StatelessWidget {
  const _UnitSwitch({
    required this.unit,
    required this.cellWidth,
    required this.onPick,
  });

  final PlannerUnit unit;
  final double cellWidth;
  final ValueChanged<PlannerUnit> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      key: const ValueKey('planner_units'),
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final u in PlannerUnit.values)
            InkWell(
              key: ValueKey('planner_unit_${u.key}'),
              onTap: () => onPick(u),
              child: Container(
                width: cellWidth,
                height: 34,
                alignment: Alignment.center,
                color: u == unit ? c.ink : c.bg,
                child: Text(
                  u.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: u == unit ? FontWeight.w600 : FontWeight.w400,
                    color: u == unit ? c.bg : c.mute,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
