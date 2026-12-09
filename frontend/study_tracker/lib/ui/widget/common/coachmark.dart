// 처음 사용 안내(코치마크)와 그 단계 목록을 보여 주는 ? 도움말
// (issues_1208 O-9). 화면은 [CoachScope]로 감싸고, 가리킬 요소는
// [CoachTarget]으로 표시한다. 단계 목록(help_texts의 [CoachStep])만 더하면
// 다른 화면에도 붙는다.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';
import 'action_sheet.dart';
import 'allow_wrap.dart';
import 'help_texts.dart';
import 'preview_frame.dart';

/// 처음 사용 안내를 화면에 들어올 때 저절로 띄울지. 테스트 설정
/// (test/flutter_test_config.dart)이 끄고 안내 테스트만 켠다.
abstract final class CoachmarkAutoStart {
  static bool enabled = true;
}

/// 가리킬 요소를 모아 두는 범위(화면 하나)
class CoachScope extends StatefulWidget {
  const CoachScope({super.key, required this.child});

  final Widget child;

  static CoachScopeState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_CoachScopeMarker>()?.state;

  @override
  State<CoachScope> createState() => CoachScopeState();
}

class CoachScopeState extends State<CoachScope> {
  final Map<String, BuildContext> _targets = {};
  bool _running = false;

  void _register(String id, BuildContext ctx) => _targets[id] = ctx;

  void _unregister(String id, BuildContext ctx) {
    if (identical(_targets[id], ctx)) _targets.remove(id);
  }

  /// 안내 막이 그려지는 상자(막을 올리는 내비게이터). 막은 이 상자를 꽉
  /// 채우므로 대상 자리도 이 상자 기준으로 잰다. 앱이 창 안의 틀(기기
  /// 미리보기)에 들어가 옮겨지거나 줄어도 창 좌표와 어긋나지 않는다.
  RenderBox? get _stage {
    final box = Navigator.of(context).context.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  /// [id] 요소가 그려진 자리(안내 막 기준 좌표). 없거나 막 밖이면 null.
  Rect? rectOf(String id) {
    final ctx = _targets[id];
    final stage = _stage;
    if (ctx == null || !ctx.mounted || stage == null) return null;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final r = MatrixUtils.transformRect(
      box.getTransformTo(stage),
      Offset.zero & box.size,
    );
    final shown = r.intersect(Offset.zero & stage.size);
    if (shown.width <= 0 || shown.height <= 0) return null;
    return shown;
  }

  /// [steps]를 차례로 보여 준다. 끝까지 보거나 건너뛰면 끝난다. 이미 보여
  /// 주는 중이면 아무것도 하지 않는다.
  Future<void> run(List<CoachStep> steps) async {
    if (_running) return;
    _running = true;
    try {
      await Navigator.of(context).push(
        PageRouteBuilder<void>(
          opaque: false,
          barrierDismissible: false,
          pageBuilder: (_, _, _) => _CoachOverlay(steps: steps, scope: this),
        ),
      );
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) =>
      _CoachScopeMarker(state: this, child: widget.child);
}

class _CoachScopeMarker extends InheritedWidget {
  const _CoachScopeMarker({required this.state, required super.child});

  final CoachScopeState state;

  @override
  bool updateShouldNotify(_CoachScopeMarker oldWidget) => false;
}

/// 안내가 가리킬 요소 표시. 미리보기 안에서는 등록하지 않는다.
class CoachTarget extends StatefulWidget {
  const CoachTarget({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  State<CoachTarget> createState() => _CoachTargetState();
}

class _CoachTargetState extends State<CoachTarget> {
  CoachScopeState? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope?._unregister(widget.id, context);
    _scope = PreviewScope.of(context) ? null : CoachScope.maybeOf(context);
    _scope?._register(widget.id, context);
  }

  @override
  void didUpdateWidget(CoachTarget old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _scope?._unregister(old.id, context);
      _scope?._register(widget.id, context);
    }
  }

  @override
  void dispose() {
    _scope?._unregister(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 반투명 막 위에 대상 하나를 비우고 그 옆에 설명 상자. 화면에 없는 대상은
/// 건너뛴다.
class _CoachOverlay extends StatefulWidget {
  const _CoachOverlay({required this.steps, required this.scope});

  final List<CoachStep> steps;
  final CoachScopeState scope;

  @override
  State<_CoachOverlay> createState() => _CoachOverlayState();
}

class _CoachOverlayState extends State<_CoachOverlay> {
  int _i = -1;
  Rect? _rect;

  @override
  void initState() {
    super.initState();
    _goTo(_next(0));
  }

  /// [from]번부터 화면에 있는 첫 단계(번호, 자리). 없으면 null.
  (int, Rect)? _next(int from) {
    for (var k = from; k < widget.steps.length; k++) {
      final r = widget.scope.rectOf(widget.steps[k].target);
      if (r != null) return (k, r);
    }
    return null;
  }

  void _goTo((int, Rect)? at) {
    if (at == null) {
      _rect = null;
      _close();
      return;
    }
    _i = at.$1;
    _rect = at.$2;
  }

  void _advance() => setState(() => _goTo(_next(_i + 1)));

  void _close() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final rect = _rect;
    if (rect == null) return const SizedBox.shrink();
    final c = context.colors;
    final step = widget.steps[_i];
    final hole = rect.inflate(4);
    final last = _next(_i + 1) == null;
    return Stack(
      key: const ValueKey('coach_overlay'),
      children: [
        // 막: 누르는 것은 아래로 가지 않는다
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: CustomPaint(
              painter: _HolePainter(hole, Colors.black.withValues(alpha: 0.55)),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _TipLayout(hole, MediaQuery.paddingOf(context)),
            child: Material(
              key: ValueKey('coach_tip_${step.target}'),
              color: c.bg,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      step.title,
                      key: const ValueKey('coach_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Flexible(
                      child: SingleChildScrollView(
                        child: AllowWrap(
                          child: Text(
                            step.text,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: TextButton(
                            key: const ValueKey('coach_skip'),
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text(
                              '건너뛰기',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FilledButton(
                            key: const ValueKey('coach_next'),
                            onPressed: last
                                ? () => Navigator.of(context).pop()
                                : _advance,
                            child: const Text(
                              '다음',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HolePainter extends CustomPainter {
  const _HolePainter(this.hole, this.color);

  final Rect hole;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 막 전체 + 비울 자리를 한 경로에 넣고 짝홀 채우기로 비운다. 경로 빼기
    // (Path.combine)는 비울 자리가 화면 안에 통째로 들어갈 때(툴바 버튼, 노란
    // 점) 비워지지 않는 그리기 엔진이 있다.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(8))),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_HolePainter old) =>
      old.hole != hole || old.color != color;
}

/// 설명 상자 자리: 대상 아래에 들어가면 아래, 아니면 위, 둘 다 안 되면 화면
/// 가운데. 가로는 대상 가운데에 맞추되 화면 안으로.
class _TipLayout extends SingleChildLayoutDelegate {
  const _TipLayout(this.target, this.safe);

  final Rect target;
  final EdgeInsets safe;

  static const double _margin = 12;
  static const double _gap = 10;
  static const double _maxWidth = 340;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final s = constraints.biggest;
    return BoxConstraints.loose(
      Size(
        math.max(
          0.0,
          math.min(_maxWidth, s.width - safe.horizontal - 2 * _margin),
        ),
        math.max(0.0, s.height - safe.vertical - 2 * _margin),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final top = safe.top + _margin;
    final bottom = size.height - safe.bottom - _margin;
    final below = target.bottom + _gap;
    final above = target.top - _gap - child.height;
    final double y;
    if (below + child.height <= bottom) {
      y = below;
    } else if (above >= top) {
      y = above;
    } else {
      y = ((size.height - child.height) / 2)
          .clamp(top, math.max(top, bottom - child.height))
          .toDouble();
    }
    final left = safe.left + _margin;
    final right = size.width - safe.right - _margin - child.width;
    final x = (target.center.dx - child.width / 2)
        .clamp(left, math.max(left, right))
        .toDouble();
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_TipLayout old) =>
      old.target != target || old.safe != safe;
}

/// 안내 단계 목록을 "요소 이름 — 한 줄 설명"으로 보여 주는 ? 도움말.
/// 맨 위 [안내 다시 보기]는 [onReplay]를 부른다.
Future<void> showCoachHelpSheet(
  BuildContext context, {
  required String title,
  required List<CoachStep> steps,
  required VoidCallback onReplay,
}) {
  return showActionSheet<void>(
    context,
    builder: (ctx) {
      final c = ctx.colors;
      return ActionSheet(
        title: title,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('닫기', maxLines: 1),
          ),
        ],
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(
              key: const ValueKey('coach_replay'),
              onPressed: () {
                Navigator.of(ctx).pop();
                onReplay();
              },
              child: const Text(
                '안내 다시 보기',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AllowWrap(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: s.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      TextSpan(text: ' — ${s.text}'),
                    ],
                  ),
                  style: TextStyle(fontSize: 14, height: 1.55, color: c.mute),
                ),
              ),
            ),
        ],
      );
    },
  );
}
