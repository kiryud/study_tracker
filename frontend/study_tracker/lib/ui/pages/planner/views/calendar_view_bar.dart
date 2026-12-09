import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/selection_style.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../feature/local/provider/app_state_provider.dart';

/// 플래너 툴바 아래 보기 줄(issues_1208 H-3·F): 왼쪽 ‹ 날짜·기간 ›(연·월·주·
/// 일), 오른쪽 계획·기록 보이기 토글(월·주·일·간트)과 나란히·겹쳐 보기
/// 버튼(주·일).
class CalendarViewBar extends ConsumerWidget {
  const CalendarViewBar({
    super.key,
    required this.mode,
    required this.periodLabel,
    required this.onPrev,
    required this.onNext,
  });

  final CalendarViewMode mode;
  final String periodLabel;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  static const double height = 36;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final show = st.calendarShow;

    Widget segment(String key, String label, bool on, VoidCallback onTap) =>
        InkWell(
          key: ValueKey(key),
          onTap: onTap,
          child: Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            alignment: Alignment.center,
            // 켜진 칸: 공통 선택 표시(프라임 바탕 + 흰 글자) 하나, 굵기 차이 없음
            color: SelectionStyle.background(c, on) ?? c.bg,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                color: SelectionStyle.foreground(c, on, c.mute),
              ),
            ),
          ),
        );

    void setShow({required bool plans, required bool records}) {
      if (!plans && !records) return; // 둘 다 끌 수 없다
      notifier.setCalendarShow(CalendarShow.of(plans: plans, records: records));
    }

    return Container(
      key: const ValueKey('cal_period_row'),
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          if (mode.hasPeriodNav) ...[
            IconButton(
              key: const ValueKey('cal_period_prev'),
              visualDensity: VisualDensity.compact,
              onPressed: onPrev,
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
            ),
            Expanded(
              child: Text(
                periodLabel,
                key: const ValueKey('cal_period_label'),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('cal_period_next'),
              visualDensity: VisualDensity.compact,
              onPressed: onNext,
              icon: const Icon(LucideIcons.chevronRight, size: 18),
            ),
          ] else
            const Spacer(),
          if (mode.hasShowToggle)
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  segment(
                    'cal_show_plans',
                    '계획',
                    show.showsPlans,
                    () => setShow(
                      plans: !show.showsPlans,
                      records: show.showsRecords,
                    ),
                  ),
                  segment(
                    'cal_show_records',
                    '기록',
                    show.showsRecords,
                    () => setShow(
                      plans: show.showsPlans,
                      records: !show.showsRecords,
                    ),
                  ),
                ],
              ),
            ),
          if (mode.hasLayoutToggle)
            IconButton(
              key: const ValueKey('cal_layout'),
              visualDensity: VisualDensity.compact,
              tooltip: st.calendarOverlay ? '겹쳐 보기' : '나란히 보기',
              // 계획·기록을 둘 다 볼 때만 바꿀 수 있다
              onPressed: show == .both
                  ? () => notifier.setCalendarOverlay(!st.calendarOverlay)
                  : null,
              icon: Icon(
                st.calendarOverlay ? LucideIcons.layers : LucideIcons.columns2,
                size: 18,
              ),
            ),
        ],
      ),
    );
  }
}
