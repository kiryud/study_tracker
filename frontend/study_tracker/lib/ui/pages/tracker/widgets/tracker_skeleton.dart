import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 트래커 타이머 칸(포모도로·스톱워치·시험) 공통 골격.
///
/// 칸마다 다른 것은 자리 안의 내용물뿐이고, 자리의 위치·크기는 본문 크기로만
/// 정해진다. 그래서 칸을 바꿔도 대상 칸·옵션 줄·조작 버튼이 움직이지 않는다.
///
/// - 가로(본문 폭 > 높이): 왼쪽 시계 칸은 본문 높이 전체(위아래 [pad])를 쓰는
///   정사각형 폭. 오른쪽 칸이 [rightMaxWidth]보다 넓어지면 남는 폭은 시계 칸이
///   갖는다(시계는 칸 가운데). 오른쪽 칸이 [rightMinWidth]보다 좁아질 때만 시계
///   칸을 줄인다. 오른쪽 칸은 위에서부터 대상 → 옵션 → 조작 → 아래 영역.
/// - 세로: 같은 순서로 시계 → 대상 → 옵션 → 조작 → 아래 영역. 시계는 아래
///   영역 최소 높이를 남긴 만큼 커진다.
/// - 아래 영역은 남는 높이 안에서만 스크롤한다. 자리가 모자라면(아주 낮은
///   창) 골격 전체를 스크롤한다.
///
/// 안전 영역: 본문은 화면 끝까지 그리고, 오른쪽 인셋은 누르는 요소(오른쪽 칸)만
/// 피한다. 아래 인셋은 아래 영역 목록의 끝 여백([bottomPadding])으로 피한다.
class TrackerSkeleton extends StatelessWidget {
  const TrackerSkeleton({
    super.key,
    required this.clock,
    required this.target,
    required this.options,
    required this.controls,
    required this.below,
  });

  final Widget clock;
  final Widget target;
  final Widget options;
  final Widget controls;
  final Widget below;

  static const targetHeight = 64.0;
  static const optionsHeight = 40.0;
  static const controlsHeight = 80.0;
  static const gap = 12.0;

  /// 시계 칸 안쪽 여백(위아래 각각)
  static const pad = 8.0;
  static const sidePad = 16.0;

  static const rightMinWidth = 320.0;
  static const rightMaxWidth = 520.0;

  /// 세로 배치에서 위 줄·조작 최대 폭
  static const barMaxWidth = 520.0;

  static const minBelowSide = 48.0;
  static const minBelowStacked = 100.0;
  static const minClock = 120.0;

  /// 대상 칸부터 아래 영역 시작까지
  static const slotsHeight =
      targetHeight + gap + optionsHeight + gap + controlsHeight + gap;

  static const clockCellKey = ValueKey('tracker_clock_cell');
  static const targetKey = ValueKey('tracker_target_slot');
  static const optionsKey = ValueKey('tracker_options_slot');
  static const controlsKey = ValueKey('tracker_controls_slot');
  static const belowKey = ValueKey('tracker_below_slot');

  /// 아래 영역 목록의 끝 여백: 아래 인셋(제스처 바)에 마지막 줄이 가리지 않게
  static double bottomPadding(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + pad;

  /// 가로 배치에서 시계 칸 폭
  static double clockCellWidth(double w, double h) {
    final byHeight = math.min(h, w - rightMinWidth);
    return math.max(byHeight, w - rightMaxWidth).clamp(0.0, w);
  }

  /// 대상 → 옵션 → 조작, 칸마다 아래 간격 포함. 높이는 [slotsHeight]로 고정.
  Widget _slotColumn() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(key: targetKey, height: targetHeight, child: target),
      const SizedBox(height: gap),
      SizedBox(key: optionsKey, height: optionsHeight, child: options),
      const SizedBox(height: gap),
      SizedBox(key: controlsKey, height: controlsHeight, child: controls),
      const SizedBox(height: gap),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final right = MediaQuery.paddingOf(context).right;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;

        if (w > h) {
          final cw = clockCellWidth(w, h);
          final fits = h - pad >= slotsHeight + minBelowSide;
          final column = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _slotColumn(),
              if (fits)
                Expanded(
                  child: KeyedSubtree(key: belowKey, child: below),
                )
              else
                SizedBox(key: belowKey, height: minBelowSide, child: below),
            ],
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                key: clockCellKey,
                width: cw,
                child: Padding(
                  padding: const EdgeInsets.all(pad),
                  child: clock,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, pad, sidePad + right, 0),
                  child: fits ? column : SingleChildScrollView(child: column),
                ),
              ),
            ],
          );
        }

        // 세로: 시계 → 대상 → 옵션 → 조작 → 아래
        final barW = math.min(w - 2 * sidePad - right, barMaxWidth);
        final byHeight = h - pad - gap - slotsHeight - minBelowStacked;
        final side = math.min(w - 2 * sidePad, byHeight);
        final fits = side >= minClock;
        final clockSide = math.max(side, minClock);
        Widget bar(Widget child) => Align(
          alignment: Alignment.topCenter,
          child: SizedBox(width: math.max(0.0, barW), child: child),
        );
        final column = Column(
          children: [
            SizedBox(
              key: clockCellKey,
              width: w,
              height: clockSide + pad,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(sidePad, pad, sidePad, 0),
                child: clock,
              ),
            ),
            const SizedBox(height: gap),
            bar(_slotColumn()),
            if (fits)
              Expanded(
                child: bar(KeyedSubtree(key: belowKey, child: below)),
              )
            else
              SizedBox(
                height: minBelowStacked,
                child: bar(KeyedSubtree(key: belowKey, child: below)),
              ),
          ],
        );
        return fits ? column : SingleChildScrollView(child: column);
      },
    );
  }
}
