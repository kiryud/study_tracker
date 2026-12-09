import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/rendering.dart';

import 'allow_wrap.dart';

/// 말줄임(…)으로 잘린 글자의 전체 내용을 보여 준다(CLAUDE.md 규칙).
///
/// - 터치: 길게 누르면 그 자리 글자가 잘렸을 때 말풍선을 띄우고, 손을 떼면
///   잠시 뒤 닫는다.
/// - 마우스(웹·윈도우): 같은 자리에 잠시 올려 두면 띄우고, 움직이면 닫는다.
///
/// 포인터를 가로채지 않고 지켜보기만 해서(Listener) 앱의 버튼·스크롤·길게
/// 누르기 동작은 그대로 동작한다. 앱 최상단(MaterialApp.builder)에 한 번 둔다.
class TruncatedTextReveal extends StatefulWidget {
  const TruncatedTextReveal({super.key, required this.child});

  final Widget child;

  /// 길게 누르기·마우스 머무름 판정 시간
  static const delay = Duration(milliseconds: 500);

  @override
  State<TruncatedTextReveal> createState() => _TruncatedTextRevealState();
}

class _TruncatedTextRevealState extends State<TruncatedTextReveal> {
  Timer? _timer;
  Timer? _hideTimer;
  Offset? _downAt;
  int? _downPointer;
  String? _text;
  Offset _at = Offset.zero;

  @override
  void dispose() {
    _timer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  /// [global] 자리의 글자가 잘려 있으면 그 전체 글자
  String? _truncatedTextAt(Offset global) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      global,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderParagraph) {
        // 배치가 끝난 뒤에만 불린다([_revealAt]). debugNeedsLayout은 배포
        // 빌드에서 읽으면 예외라 쓰지 않는다.
        if (!target.attached) return null;
        if (!target.didExceedMaxLines) return null;
        final text = target.text.toPlainText(includeSemanticsLabels: false);
        return text.trim().isEmpty ? null : text;
      }
    }
    return null;
  }

  void _arm(Offset global) {
    _timer?.cancel();
    _timer = Timer(TruncatedTextReveal.delay, () => _revealAt(global));
  }

  /// 화면이 다 그려진 뒤에만 찾는다. 다시 그릴 차례가 남아 있으면 배치가
  /// 끝나지 않은 렌더 객체를 건드리게 되므로(배포 빌드에서는 debugNeedsLayout
  /// 검사가 없음) 그 프레임이 끝난 뒤로 미룬다.
  /// [laidOut]: 프레임이 막 끝난 뒤(배치 완료)라 바로 찾아도 됨
  void _revealAt(Offset global, {bool laidOut = false}) {
    if (!mounted) return;
    final scheduler = SchedulerBinding.instance;
    if (!laidOut &&
        (scheduler.hasScheduledFrame ||
            scheduler.schedulerPhase != SchedulerPhase.idle)) {
      scheduler.addPostFrameCallback((_) => _revealAt(global, laidOut: true));
      return;
    }
    final text = _truncatedTextAt(global);
    if (text == null) return;
    _hideTimer?.cancel();
    setState(() {
      _text = text;
      _at = global;
    });
  }

  void _hide({Duration after = Duration.zero}) {
    _timer?.cancel();
    _hideTimer?.cancel();
    if (_text == null) return;
    if (after == Duration.zero) {
      setState(() => _text = null);
    } else {
      _hideTimer = Timer(after, () {
        if (mounted) setState(() => _text = null);
      });
    }
  }

  bool _isMouse(PointerEvent e) => e.kind == PointerDeviceKind.mouse;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      opaque: false,
      hitTestBehavior: HitTestBehavior.translucent,
      onHover: (e) {
        if (_downAt != null &&
            (e.position - _downAt!).distance < kTouchSlop / 3) {
          return;
        }
        _downAt = e.position;
        _hide();
        _arm(e.position);
      },
      onExit: (_) {
        _downAt = null;
        _hide();
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          if (_isMouse(e)) {
            _hide();
            return;
          }
          _downPointer = e.pointer;
          _downAt = e.position;
          _hide();
          _arm(e.position);
        },
        onPointerMove: (e) {
          if (_isMouse(e) || e.pointer != _downPointer) return;
          if ((e.position - (_downAt ?? e.position)).distance > kTouchSlop) {
            _timer?.cancel();
          }
        },
        onPointerUp: (e) {
          if (_isMouse(e) || e.pointer != _downPointer) return;
          _downPointer = null;
          _timer?.cancel();
          _hide(after: const Duration(milliseconds: 1500));
        },
        onPointerCancel: (e) {
          if (e.pointer != _downPointer) return;
          _downPointer = null;
          _hide();
        },
        child: Stack(
          children: [widget.child, if (_text != null) _bubble(context, _text!)],
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context, String text) {
    const maxW = 280.0;
    // [_at]은 창 좌표다. 말풍선은 이 위젯 안에 그리므로 이 위젯 기준으로
    // 옮긴다(앱이 기기 미리보기 틀 안에서 옮겨지고 줄어도 손가락 자리에).
    final box = this.context.findRenderObject()! as RenderBox;
    final size = box.size;
    final at = box.globalToLocal(_at);
    final w = maxW.clamp(0.0, size.width - 16);
    final left = (at.dx - w / 2).clamp(8.0, size.width - w - 8);
    // 손가락·커서에 가리지 않게 위쪽에, 위가 모자라면 아래쪽에
    final above = at.dy > 90;
    return Positioned(
      left: left,
      width: w,
      top: above ? null : at.dy + 28,
      bottom: above ? size.height - at.dy + 20 : null,
      child: IgnorePointer(
        child: Semantics(
          liveRegion: true,
          child: Align(
            alignment: Alignment.center,
            child: Material(
              color: const Color(0xF0303338),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                // 전체 글자를 보여 주는 곳이라 줄바꿈 허용
                child: AllowWrap(
                  child: Text(
                    text,
                    key: const ValueKey('truncated-text-reveal'),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Colors.white,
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
}
