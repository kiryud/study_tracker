// 캘린더 연·월 보기에서 날짜를 누르면 뜨는 작은 창(issues_1208b AZ-2). 칸이
// 작아 안 보이는 그날 내용(계획·기록·날짜 항목)을 색 점 + 이름 한 줄씩 보이고,
// 창 안 [일 보기]로 그날 일 보기로 간다. 창 밖을 누르면 닫힌다.
// 버튼은 고정하고 목록만 스크롤한다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/calendar_entries.dart';
import '../../../widget/common/node_color.dart';

/// [anchor] 칸 옆에 [day]의 작은 창을 띄운다. [일 보기]를 누르면 창을 닫고
/// [onOpenDay]를 부른다.
Future<void> showDayPeek(
  BuildContext anchor, {
  required int day,
  required VoidCallback onOpenDay,
}) {
  // 칸 자리는 창을 그릴 내비게이터 좌표로(앱이 화면 일부에 그려질 때도 맞게)
  final nav = Navigator.of(anchor);
  final box = anchor.findRenderObject()! as RenderBox;
  final rect =
      box.localToGlobal(Offset.zero, ancestor: nav.context.findRenderObject()) &
      box.size;
  return nav.push(
    _DayPeekRoute(
      anchor: rect,
      day: day,
      onOpenDay: onOpenDay,
      barrierLabel: MaterialLocalizations.of(anchor).modalBarrierDismissLabel,
    ),
  );
}

class _DayPeekRoute extends PopupRoute<void> {
  _DayPeekRoute({
    required this.anchor,
    required this.day,
    required this.onOpenDay,
    required this.barrierLabel,
  });

  final Rect anchor;
  final int day;
  final VoidCallback onOpenDay;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => FadeTransition(
    opacity: animation,
    child: CustomSingleChildLayout(
      delegate: _PeekLayout(anchor, MediaQuery.paddingOf(context)),
      child: _DayPeekCard(
        day: day,
        onOpenDay: () {
          Navigator.of(context).pop();
          onOpenDay();
        },
      ),
    ),
  );
}

/// 칸 아래에 놓고, 아래 자리가 모자라면 위에 놓는다. 가로는 칸 가운데에
/// 맞추되 화면 안으로 민다. 높이는 놓을 쪽의 남은 자리까지.
class _PeekLayout extends SingleChildLayoutDelegate {
  _PeekLayout(this.anchor, this.safe);

  final Rect anchor;
  final EdgeInsets safe;

  static const _gap = 4.0;
  static const _margin = 8.0;

  /// 창 최대 폭(좁은 화면에서는 여백을 뺀 화면 폭)
  static const _maxWidth = 280.0;

  static double widthFor(double screenW) =>
      math.max(0.0, math.min(screenW - 2 * _margin, _maxWidth));

  double _below(Size s) => s.height - safe.bottom - _margin - anchor.bottom;
  double _above(Size s) => anchor.top - safe.top - _margin;
  bool _placeBelow(Size s) => _below(s) >= _above(s);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final s = constraints.biggest;
    final room = (_placeBelow(s) ? _below(s) : _above(s)) - _gap;
    return BoxConstraints(
      maxWidth: widthFor(s.width),
      maxHeight: math.max(0.0, room),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = (anchor.center.dx - child.width / 2)
        .clamp(_margin, math.max(_margin, size.width - _margin - child.width))
        .toDouble();
    final y = _placeBelow(size)
        ? anchor.bottom + _gap
        : anchor.top - _gap - child.height;
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_PeekLayout old) =>
      old.anchor != anchor || old.safe != safe;
}

class _DayPeekCard extends ConsumerWidget {
  const _DayPeekCard({required this.day, required this.onOpenDay});

  final int day;
  final VoidCallback onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    // 계획 → 기록 → 날짜 항목
    final entries = calendarEntriesOn(st, day, st.calendarShow);
    final rows = <(Color, String)>[
      for (final e in entries.where((e) => e.isPlan))
        (nodeDotColor(st, e.nodeId) ?? c.amber, calendarCardTitle(st, e)),
      for (final e in entries.where((e) => !e.isPlan))
        (nodeDotColor(st, e.nodeId) ?? c.amber, calendarCardTitle(st, e)),
      for (final it in st.dateItemsOn(day))
        (AppColors.parseHex(it.colorHex), it.name),
    ];
    return Material(
      key: const ValueKey('day_peek'),
      color: c.bg,
      elevation: 6,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rows.isNotEmpty)
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                children: [
                  for (final (i, (color, name)) in rows.indexed)
                    Padding(
                      key: ValueKey('day_peek_row_$i'),
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: c.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const ValueKey('day_peek_open'),
                onPressed: onOpenDay,
                child: const Text('일 보기', maxLines: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
