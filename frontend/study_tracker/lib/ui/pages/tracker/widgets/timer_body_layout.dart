import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 타이머 화면 몸통 배치. 자식은 [위 줄(대상·아이콘), 시계, 조작, 아래] 네 개.
/// [below](계층별 시간)는 시계 크기를 정할 때 세지 않고 몸통 아래에 붙인다.
/// 그래서 측정 중 계층 줄이 생겨도 시계·버튼은 제자리이고, 넘치는 만큼은
/// 바깥 스크롤로 본다.
///
/// - 위아래: 위 줄과 조작을 먼저 놓고 남는 높이를 시계 칸이 전부 차지한다.
///   창이 커지면 시계도 커지고, 줄면 작아진다(상한 없음).
/// - 좌우: 남는 높이가 [minClock]보다 모자라고 폭이 넉넉하면(가로로 눕힌 폰,
///   납작한 창) 왼쪽에 시계, 오른쪽에 위 줄·조작을 둔다. 창 크기 구간이 아니라
///   이 영역이 실제로 받은 크기로 판정한다.
/// - [clockFirst]면(heightCompact 창) 높이와 상관없이 좌우로 두고, 시계 칸을
///   본문 높이만 한 정사각형으로 먼저 잡는다(앱 바 아래 위아래 여백이 고르게).
///   오른쪽 칸은 남는 폭 전부(모자라면 줄여서). 오른쪽 칸이 [sideMinVisible]
///   보다 좁아질 만큼 폭이 모자랄 때만 시계 칸 폭을 줄인다.
/// - 둘 다 안 되면 위아래로 두되 시계는 [minClock]을 지키고, 넘치는 만큼은
///   바깥 스크롤에 맡긴다.
///
/// 바깥 SingleChildScrollView 안에 두므로 높이 제약이 없어, 보이는 높이를
/// [viewportHeight]로 따로 받는다.
class TimerBodyLayout extends MultiChildRenderObjectWidget {
  TimerBodyLayout({
    super.key,
    required this.viewportHeight,
    this.clockFirst = false,
    required Widget top,
    required Widget clock,
    required Widget controls,
    Widget below = const SizedBox.shrink(),
  }) : super(children: [top, clock, controls, below]);

  final double viewportHeight;

  /// 좌우 배치로 고정하고 시계 칸을 높이만큼 먼저 잡음(가로 폰). false면
  /// 남는 높이로 판정.
  final bool clockFirst;

  /// 시계 칸 최소 크기
  static const minClock = 160.0;

  /// 바깥 스크롤의 여백
  static const padding = EdgeInsets.fromLTRB(16, 14, 16, 36);
  static const verticalPadding = 50.0;

  /// 가로 폰(heightCompact): 시계 칸이 본문 높이를 거의 다 쓰게 위아래 8
  static const compactPadding = EdgeInsets.fromLTRB(16, 8, 16, 8);
  static const compactVerticalPadding = 16.0;
  static const horizontalPadding = 32.0;

  /// 위아래로 쌓을 때 위 줄·조작이 보통 차지하는 높이(배율 1.0, 하위 대상 없음)
  static const _stackedBarsHeight = 56.0 + gapTop + gapControls + 138.0;

  /// 이 높이면 위아래로는 시계 최솟값이 안 나와 좌우 배치가 된다(어림).
  /// 오늘 측정 패널 폭을 정할 때 쓴다. 실제 배치는 performLayout이 정한다.
  static bool isShort(double viewportHeight) =>
      viewportHeight < _stackedBarsHeight + minClock;

  /// 좌우 배치에 필요한 폭: 높이만 한 시계 + 간격 + 오른쪽 칸 기본 폭
  static double sideNeedWidth(double viewportHeight) =>
      math.max(minClock, viewportHeight) + sideGap + sideMinWidth;

  /// 위 줄·조작의 최대 폭(시계는 이보다 넓어질 수 있음)
  static const barMaxWidth = 520.0;

  /// 위 줄 아래, 조작 위 간격
  static const gapTop = 16.0;

  /// 몸통과 아래(계층별 시간) 사이
  static const gapBelow = 18.0;
  static const gapControls = 8.0;

  /// 좌우 배치: 시계와 오른쪽 칸 사이, 오른쪽 칸 폭 범위
  static const sideGap = 24.0;
  static const sideMinWidth = 280.0;

  /// 좌우 배치를 쓰려면 오른쪽 칸이 적어도 이만큼은 보여야 함(줄여서)
  static const sideMinVisible = 140.0;
  static const sideMaxWidth = 420.0;

  @override
  RenderTimerBodyLayout createRenderObject(BuildContext context) =>
      RenderTimerBodyLayout(viewportHeight, clockFirst);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTimerBodyLayout renderObject,
  ) {
    renderObject
      ..viewportHeight = viewportHeight
      ..clockFirst = clockFirst;
  }
}

class _TimerBodyParentData extends ContainerBoxParentData<RenderBox> {}

class RenderTimerBodyLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TimerBodyParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TimerBodyParentData> {
  RenderTimerBodyLayout(this._viewportHeight, this._clockFirst);

  bool _clockFirst;
  set clockFirst(bool v) {
    if (v == _clockFirst) return;
    _clockFirst = v;
    markNeedsLayout();
  }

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
    final below = childAfter(controls)!;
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

    // 좌우로 두면: 시계는 높이만큼(오른쪽 칸 기본 폭을 남기고), 오른쪽 칸은
    // 나머지. 오른쪽이 모자라면 줄여서(축소) 넣는다.
    final sideAvail = w - TimerBodyLayout.sideGap;
    final first = _clockFirst;
    _side =
        first ||
        (rest < t && h >= t && sideAvail - t >= TimerBodyLayout.sideMinVisible);
    _rightScale = 1;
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
          _placeBelow(
            below,
            w,
            barW,
            topH +
                TimerBodyLayout.gapTop +
                clockH +
                TimerBodyLayout.gapControls +
                ctrlH,
          ),
        ),
      );
      return;
    }

    // 시계 먼저면 시계 칸 = 높이만 한 정사각형(오른쪽 칸 최소 폭은 남김),
    // 오른쪽 칸은 간격을 뺀 나머지 전부.
    final clockW = first
        ? math.max(0.0, math.min(h, sideAvail - TimerBodyLayout.sideMinVisible))
        : sideAvail - TimerBodyLayout.sideMinWidth >= t
        ? math.min(h, sideAvail - TimerBodyLayout.sideMinWidth)
        : math.min(h, math.max(t, sideAvail / 2));
    final rightW = first
        ? math.max(0.0, sideAvail - clockW)
        : math.min(sideAvail - clockW, TimerBodyLayout.sideMaxWidth);

    // 오른쪽 칸: 기본 폭(sideMinWidth) 이상으로 배치한 뒤, 받은 폭·높이에
    // 맞게 비율을 줄인다.
    double layRight(double width) =>
        _layWidth(top, width) + TimerBodyLayout.gapTop + _layWidth(controls, width);
    var scale = math.min(1.0, rightW / TimerBodyLayout.sideMinWidth);
    var rightH = layRight(rightW / scale);
    if (rightH * scale > h) {
      scale = h / rightH;
      rightH = layRight(rightW / scale);
      scale = math.min(scale, h / rightH);
    }
    _rightScale = scale;

    clock.layout(BoxConstraints.tight(Size(clockW, h)));
    _place(clock, 0, 0);
    final rx = clockW + TimerBodyLayout.sideGap;
    final ry = (h - rightH * scale) / 2;
    _place(top, rx, ry);
    _place(controls, rx, ry + (top.size.height + TimerBodyLayout.gapTop) * scale);
    size = constraints.constrain(Size(w, _placeBelow(below, w, barW, h)));
  }

  /// 아래 자식을 몸통([mainH]) 밑 가운데에 놓고 전체 높이를 돌려준다.
  double _placeBelow(RenderBox below, double w, double barW, double mainH) {
    final bh = _layWidth(below, barW);
    if (bh <= 0) {
      _place(below, 0, mainH);
      return mainH;
    }
    _place(below, (w - barW) / 2, mainH + TimerBodyLayout.gapBelow);
    return mainH + TimerBodyLayout.gapBelow + bh;
  }

  /// 좌우 배치에서 오른쪽 칸(위 줄·조작)을 줄인 비율. 1이면 원래 크기.
  double get rightScale => _rightScale;
  double _rightScale = 1;

  /// 줄이는 것은 오른쪽 칸(위 줄·조작)만
  bool _scaled(RenderBox child) =>
      _side &&
      _rightScale < 1 &&
      (child == firstChild || child == childAfter(childAfter(firstChild!)!));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    var child = lastChild;
    while (child != null) {
      final pd = child.parentData! as _TimerBodyParentData;
      final hit = _scaled(child)
          ? result.addWithPaintTransform(
              transform: _transformOf(pd.offset),
              position: position,
              hitTest: (r, p) => child!.hitTest(r, position: p),
            )
          : result.addWithPaintOffset(
              offset: pd.offset,
              position: position,
              hitTest: (r, p) => child!.hitTest(r, position: p),
            );
      if (hit) return true;
      child = pd.previousSibling;
    }
    return false;
  }

  Matrix4 _transformOf(Offset o) => Matrix4.identity()
    ..translateByDouble(o.dx, o.dy, 0, 1)
    ..scaleByDouble(_rightScale, _rightScale, 1, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final pd = child.parentData! as _TimerBodyParentData;
    if (_scaled(child)) {
      transform.multiply(_transformOf(pd.offset));
    } else {
      transform.translateByDouble(pd.offset.dx, pd.offset.dy, 0, 1);
    }
  }

  final _layers = <RenderBox, LayerHandle<TransformLayer>>{};

  @override
  void dispose() {
    for (final l in _layers.values) {
      l.layer = null;
    }
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    var child = firstChild;
    while (child != null) {
      final pd = child.parentData! as _TimerBodyParentData;
      if (_scaled(child)) {
        final handle = _layers.putIfAbsent(child, LayerHandle.new);
        handle.layer = context.pushTransform(
          needsCompositing,
          offset,
          _transformOf(pd.offset),
          (c, o) => c.paintChild(child!, o),
          oldLayer: handle.layer,
        );
      } else {
        _layers[child]?.layer = null;
        context.paintChild(child, pd.offset + offset);
      }
      child = pd.nextSibling;
    }
  }
}
