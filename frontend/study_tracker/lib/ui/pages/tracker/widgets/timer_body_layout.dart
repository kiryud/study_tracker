import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 타이머 화면 몸통 배치. 자식은 [위 줄(대상·아이콘), 시계, 조작] 세 개.
///
/// - 위아래: 위 줄과 조작을 먼저 놓고 남는 높이를 시계 칸이 전부 차지한다.
///   창이 커지면 시계도 커지고, 줄면 작아진다(상한 없음).
/// - 좌우: 남는 높이가 [minClock]보다 모자라고 폭이 넉넉하면(가로로 눕힌 폰,
///   납작한 창) 왼쪽에 시계, 오른쪽에 위 줄·조작을 둔다. 창 크기 구간이 아니라
///   이 영역이 실제로 받은 크기로 판정한다.
/// - 둘 다 안 되면 위아래로 두되 시계는 [minClock]을 지키고, 넘치는 만큼은
///   바깥 스크롤에 맡긴다.
///
/// 바깥 SingleChildScrollView 안에 두므로 높이 제약이 없어, 보이는 높이를
/// [viewportHeight]로 따로 받는다.
class TimerBodyLayout extends MultiChildRenderObjectWidget {
  TimerBodyLayout({
    super.key,
    required this.viewportHeight,
    required Widget top,
    required Widget clock,
    required Widget controls,
  }) : super(children: [top, clock, controls]);

  final double viewportHeight;

  /// 시계 칸 최소 크기
  static const minClock = 160.0;

  /// 위 줄·조작의 최대 폭(시계는 이보다 넓어질 수 있음)
  static const barMaxWidth = 520.0;

  /// 위 줄 아래, 조작 위 간격
  static const gapTop = 16.0;
  static const gapControls = 8.0;

  /// 좌우 배치: 시계와 오른쪽 칸 사이, 오른쪽 칸 폭 범위
  static const sideGap = 24.0;
  static const sideMinWidth = 280.0;
  static const sideMaxWidth = 420.0;

  @override
  RenderTimerBodyLayout createRenderObject(BuildContext context) =>
      RenderTimerBodyLayout(viewportHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTimerBodyLayout renderObject,
  ) {
    renderObject.viewportHeight = viewportHeight;
  }
}

class _TimerBodyParentData extends ContainerBoxParentData<RenderBox> {}

class RenderTimerBodyLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TimerBodyParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TimerBodyParentData> {
  RenderTimerBodyLayout(this._viewportHeight);

  double _viewportHeight;
  set viewportHeight(double v) {
    if (v == _viewportHeight) return;
    _viewportHeight = v;
    markNeedsLayout();
  }

  /// 마지막 배치가 좌우였는지(테스트용)
  bool get isSideBySide => _side;
  bool _side = false;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TimerBodyParentData) {
      child.parentData = _TimerBodyParentData();
    }
  }

  static double _layWidth(RenderBox b, double width) {
    b.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    return b.size.height;
  }

  void _place(RenderBox b, double x, double y) =>
      (b.parentData! as _TimerBodyParentData).offset = Offset(x, y);

  @override
  void performLayout() {
    const t = TimerBodyLayout.minClock;
    final top = firstChild!;
    final clock = childAfter(top)!;
    final controls = childAfter(clock)!;
    final w = constraints.maxWidth;
    final h = _viewportHeight;

    // 위아래로 쌓으면 시계에 남는 높이
    final barW = math.min(w, TimerBodyLayout.barMaxWidth);
    final topH = _layWidth(top, barW);
    final ctrlH = _layWidth(controls, barW);
    final rest =
        h -
        topH -
        TimerBodyLayout.gapTop -
        TimerBodyLayout.gapControls -
        ctrlH;

    // 좌우로 두면: 오른쪽 칸은 범위 안에서 시계가 높이만큼 넓어지게
    final rightW = (w - TimerBodyLayout.sideGap - h).clamp(
      TimerBodyLayout.sideMinWidth,
      TimerBodyLayout.sideMaxWidth,
    );
    final leftW = w - TimerBodyLayout.sideGap - rightW;
    _side = rest < t && h >= t && leftW >= t;

    if (!_side) {
      final clockH = math.max(rest, t);
      clock.layout(BoxConstraints.tight(Size(w, clockH)));
      final x = (w - barW) / 2;
      _place(top, x, 0);
      _place(clock, 0, topH + TimerBodyLayout.gapTop);
      _place(
        controls,
        x,
        topH + TimerBodyLayout.gapTop + clockH + TimerBodyLayout.gapControls,
      );
      size = constraints.constrain(
        Size(
          w,
          topH +
              TimerBodyLayout.gapTop +
              clockH +
              TimerBodyLayout.gapControls +
              ctrlH,
        ),
      );
      return;
    }

    final sideTopH = _layWidth(top, rightW);
    final sideCtrlH = _layWidth(controls, rightW);
    final rightH = sideTopH + TimerBodyLayout.gapTop + sideCtrlH;
    final total = math.max(h, rightH);
    clock.layout(BoxConstraints.tight(Size(leftW, h)));
    _place(clock, 0, (total - h) / 2);
    final rx = leftW + TimerBodyLayout.sideGap;
    final ry = (total - rightH) / 2;
    _place(top, rx, ry);
    _place(controls, rx, ry + sideTopH + TimerBodyLayout.gapTop);
    size = constraints.constrain(Size(w, total));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
