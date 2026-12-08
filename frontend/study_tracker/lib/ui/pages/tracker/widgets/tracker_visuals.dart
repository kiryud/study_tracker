import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../models/pomodoro_color_pair.dart';

/// ver.1.0.1 포모도로 원판 위젯:
/// - 숫자 없이 원판으로만 표시
/// - 남은 시간이 시계 반대 방향으로 감소
/// - 색: 집중 = 색 쌍 메인, 휴식 = 서브, 휴식 끔 2바퀴째부터 = 메인에 흰색을 섞은 색
/// - 별 = 메인, 아우라 = 그 순간 원판 색에 흰색을 섞은 색
/// - 아우라 발광 및 12시 방향부터 시계 방향 30°(1~12번째), 사이 15°(13~24번째) 십자별 최대 24개 표시
class PomodoroDiscWidget extends StatefulWidget {
  const PomodoroDiscWidget({
    super.key,
    required this.fraction,
    required this.lap,
    required this.isBreak,
    required this.stars,
    required this.size,
    required this.pair,
    required this.auraEnabled,
    this.darkSurfaceOverride,
    this.fitTicks = false,
  });

  final double fraction;
  final int lap;
  final bool isBreak;
  final int stars;
  final double size;
  final PomodoroColorPair pair;
  final bool auraEnabled;
  final Color? darkSurfaceOverride;

  /// true면 눈금(과 그 자리의 별) 바깥 끝이 칸 가장자리에 닿게 키운다
  /// (가로 폰). 아우라는 칸 가장자리까지만 번진다.
  final bool fitTicks;

  /// 원판 가장자리(r)에서 큰 눈금 바깥 끝까지
  static const tickOuter = 14.0;

  /// 별은 눈금 자리(r+6 ~ r+14) 위에, 그 자리 눈금을 가리며 놓인다.
  /// 바깥 끝이 눈금 바깥 끝(r+14)과 같다.
  static const starRing = 9.0;
  static const starHalf = 5.0;

  /// 칸 가장자리에서 원판 가장자리까지
  static double insetFor({required bool fitTicks}) => fitTicks ? tickOuter : 26;

  /// [size] 칸에서 눈금 바깥 지름
  static double tickDiameter(double size, {required bool fitTicks}) =>
      size - 2 * (insetFor(fitTicks: fitTicks) - tickOuter);

  @override
  State<PomodoroDiscWidget> createState() => _PomodoroDiscWidgetState();
}

class _PomodoroDiscWidgetState extends State<PomodoroDiscWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _auraCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _auraCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pair = widget.pair;
    final activeColor = pair.activeColor(
      isBreak: widget.isBreak,
      lap: widget.lap,
    );
    final passedBg = widget.darkSurfaceOverride ?? c.surf2;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _auraCtrl,
        builder: (context, _) {
          final pulse = 0.65 + 0.35 * _auraCtrl.value;
          return CustomPaint(
            painter: _PomodoroDiscPainter(
              fraction: widget.fraction,
              lap: widget.lap,
              isBreak: widget.isBreak,
              stars: widget.stars.clamp(0, 24),
              firstLapColor: pair.main,
              auraColor: PomodoroColorPair.auraOf(activeColor),
              activeColor: activeColor,
              passedColor: passedBg,
              pinFillColor: widget.darkSurfaceOverride != null
                  ? const Color(0xFF0B0D12)
                  : c.bg,
              tickColor: c.mute,
              auraEnabled: widget.auraEnabled,
              auraPulse: pulse,
              fitTicks: widget.fitTicks,
            ),
          );
        },
      ),
    );
  }
}

class _PomodoroDiscPainter extends CustomPainter {
  const _PomodoroDiscPainter({
    required this.fraction,
    required this.lap,
    required this.isBreak,
    required this.stars,
    required this.firstLapColor,
    required this.activeColor,
    required this.passedColor,
    required this.pinFillColor,
    required this.tickColor,
    required this.auraEnabled,
    required this.auraPulse,
    required this.auraColor,
    this.fitTicks = false,
  });

  static const tickOuter = PomodoroDiscWidget.tickOuter;
  static const starRing = PomodoroDiscWidget.starRing;
  static const starHalf = PomodoroDiscWidget.starHalf;
  static double insetFor({required bool fitTicks}) =>
      PomodoroDiscWidget.insetFor(fitTicks: fitTicks);

  final double fraction;
  final int lap;
  final bool isBreak;
  final int stars;
  final Color firstLapColor;
  final Color activeColor;
  final Color passedColor;
  final Color pinFillColor;
  final Color tickColor;
  final bool auraEnabled;
  final double auraPulse;
  final Color auraColor;
  final bool fitTicks;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = (size.shortestSide / 2) - insetFor(fitTicks: fitTicks);
    // 별 번짐 등 무엇도 칸에 들어가는 원 밖으로 그리지 않는다(issues_1208 AC)
    canvas.save();
    canvas.clipPath(
      Path()..addOval(
        Rect.fromCircle(center: center, radius: size.shortestSide / 2),
      ),
    );

    // 1) 은은한 아우라: 원판 바깥으로만 빛난다(원판 안쪽 색은 그대로).
    // 아우라도 칸 안에서 사라지게 칸 가장자리까지만(칸 밖으로 번지면 쪽
    // 넘기기 칸에 평평하게 잘린다, issues_1208 AC). 원판 크기는 그대로.
    final auraRadius = math.min(
      r + 20 * (0.98 + 0.05 * auraPulse),
      size.shortestSide / 2,
    );
    if (auraEnabled && auraRadius > r) {
      final edge = r / auraRadius; // 원판 가장자리 위치(0~1)
      final auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            auraColor.withValues(alpha: 0.34 * auraPulse),
            auraColor.withValues(alpha: 0.16 * auraPulse),
            auraColor.withValues(alpha: 0.0),
          ],
          stops: [edge, edge + (1 - edge) * 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: auraRadius));
      final ring = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: center, radius: auraRadius)),
        Path()..addOval(Rect.fromCircle(center: center, radius: r)),
      );
      canvas.drawPath(ring, auraPaint);
    }

    // 2) 바탕 원판 (지나간 부분 회색, 휴식 끔 2바퀴 이상은 1바퀴 색 연하게)
    final underPaint = Paint()
      ..color = (lap >= 2 && !isBreak)
          ? firstLapColor.withValues(alpha: 0.35)
          : passedColor;
    canvas.drawCircle(center, r, underPaint);

    // 3) 남은 시간 부채꼴 (12시 기준 시계 방향 아크로 그리면 frac 증가 시 시계 반대 방향으로 줄어듦)
    final rem = (1.0 - fraction).clamp(0.0, 1.0);
    if (rem > 0.0001) {
      final sectorPaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.fill;
      if (rem >= 0.9999) {
        canvas.drawCircle(center, r, sectorPaint);
      } else {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: r),
          -math.pi / 2,
          rem * 2 * math.pi,
          true,
          sectorPaint,
        );
      }
    }

    // 4) 둘레 12개 눈금. 별(1~12번째)이 있는 자리의 눈금은 별이 대신한다.
    for (int k = 0; k < 12; k++) {
      if (k < stars) continue;
      final angle = (k / 12) * 2 * math.pi - math.pi / 2;
      final isMajor = k % 3 == 0;
      final p1 = Offset(
        center.dx + (r + 6) * math.cos(angle),
        center.dy + (r + 6) * math.sin(angle),
      );
      final width = isMajor ? 2.0 : 1.0;
      // 둥근 끝(선 두께 절반)까지 넣어 바깥 끝이 r + tickOuter
      final outer = r + (isMajor ? tickOuter : 10) - width / 2;
      final p2 = Offset(
        center.dx + outer * math.cos(angle),
        center.dy + outer * math.sin(angle),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = tickColor
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    // 5) 중앙 핀
    canvas.drawCircle(center, 7, Paint()..color = pinFillColor);
    canvas.drawCircle(
      center,
      7,
      Paint()
        ..color = tickColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // 6) 십자별 (1~12번째: 0°부터 30° 간격, 13~24번째: +15° 사잇각)
    final starRadius = r + starRing;
    for (int k = 0; k < stars; k++) {
      final deg = k < 12 ? k * 30.0 : (k - 12) * 30.0 + 15.0;
      final rad = deg * math.pi / 180.0;
      final pos = Offset(
        center.dx + starRadius * math.sin(rad),
        center.dy - starRadius * math.cos(rad),
      );
      _drawCrossStar(canvas, pos, starHalf, firstLapColor);
    }
    canvas.restore();
  }

  void _drawCrossStar(Canvas canvas, Offset c, double halfSize, Color color) {
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final path = Path()
      ..moveTo(c.dx, c.dy - halfSize)
      ..cubicTo(
        c.dx + halfSize * 0.12,
        c.dy - halfSize * 0.25,
        c.dx + halfSize * 0.25,
        c.dy - halfSize * 0.12,
        c.dx + halfSize,
        c.dy,
      )
      ..cubicTo(
        c.dx + halfSize * 0.25,
        c.dy + halfSize * 0.12,
        c.dx + halfSize * 0.12,
        c.dy + halfSize * 0.25,
        c.dx,
        c.dy + halfSize,
      )
      ..cubicTo(
        c.dx - halfSize * 0.12,
        c.dy + halfSize * 0.25,
        c.dx - halfSize * 0.25,
        c.dy + halfSize * 0.12,
        c.dx - halfSize,
        c.dy,
      )
      ..cubicTo(
        c.dx - halfSize * 0.25,
        c.dy - halfSize * 0.12,
        c.dx - halfSize * 0.12,
        c.dy - halfSize * 0.25,
        c.dx,
        c.dy - halfSize,
      )
      ..close();
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PomodoroDiscPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.lap != lap ||
        oldDelegate.isBreak != isBreak ||
        oldDelegate.stars != stars ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.auraEnabled != auraEnabled ||
        oldDelegate.auraPulse != auraPulse ||
        oldDelegate.auraColor != auraColor ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.firstLapColor != firstLapColor ||
        oldDelegate.fitTicks != fitTicks;
  }
}

/// 카운트다운·카운트업·시험 타이머 전용 숫자 표시 스킨 (일반 숫자 / 7세그먼트 LED / 네온·닉시)
class DigitalClockDisplay extends StatelessWidget {
  const DigitalClockDisplay({
    super.key,
    required this.text,
    required this.skin,
    this.large = true,
    this.overrideTextColor,
  });

  final String text;
  final NumberSkin skin;
  final bool large;
  final Color? overrideTextColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    switch (skin) {
      case .led:
        return _SevenSegmentLedClock(text: text, digitHeight: large ? 60 : 36);
      case .nixie:
        return _NixieTubeClock(text: text, large: large);
      case .plain:
        return Text(
          text,
          style: TextStyle(
            fontSize: large ? 58 : 30,
            fontWeight: FontWeight.w300,
            letterSpacing: 1.0,
            color: overrideTextColor ?? c.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
    }
  }
}

class _NixieTubeClock extends StatelessWidget {
  const _NixieTubeClock({required this.text, required this.large});

  final String text;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final w = large ? 42.0 : 28.0;
    final h = large ? 66.0 : 44.0;
    final fs = large ? 42.0 : 26.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ch in text.split(''))
          if (ch == ':')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Text(
                ':',
                style: TextStyle(
                  fontSize: fs * 0.75,
                  color: const Color(0xFFFFB648),
                  shadows: const [
                    Shadow(color: Color(0xFFFF6A00), blurRadius: 10),
                  ],
                ),
              ),
            )
          else
            Container(
              width: w,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                  bottom: Radius.circular(6),
                ),
                border: Border.all(color: const Color(0xFF4A3020)),
                gradient: const RadialGradient(
                  center: Alignment(0, -0.3),
                  radius: 0.85,
                  colors: [Color(0xFF3A2416), Color(0xFF120B07)],
                ),
              ),
              child: Text(
                ch,
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: fs,
                  color: const Color(0xFFFFB648),
                  shadows: const [
                    Shadow(color: Color(0xFFFF8A00), blurRadius: 8),
                    Shadow(color: Color(0xFFFF5A00), blurRadius: 16),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _SevenSegmentLedClock extends StatelessWidget {
  const _SevenSegmentLedClock({required this.text, required this.digitHeight});

  final String text;
  final double digitHeight;

  @override
  Widget build(BuildContext context) {
    final digitWidth = digitHeight * 0.56;
    final colonWidth = digitHeight * 0.24;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF120606),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < text.length; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            SizedBox(
              width: text[i] == ':' ? colonWidth : digitWidth,
              height: digitHeight,
              child: CustomPaint(painter: _LedCharPainter(char: text[i])),
            ),
          ],
        ],
      ),
    );
  }
}

class _LedCharPainter extends CustomPainter {
  const _LedCharPainter({
    required this.char,
    this.activeColor = const Color(0xFFFF3B30),
  });

  final String char;

  /// 켜진 칸 색(꺼진 칸은 같은 색을 아주 옅게)
  final Color activeColor;

  static const Map<String, String> _segMap = {
    '0': 'abcdef',
    '1': 'bc',
    '2': 'abged',
    '3': 'abgcd',
    '4': 'fgbc',
    '5': 'afgcd',
    '6': 'afgedc',
    '7': 'abc',
    '8': 'abcdefg',
    '9': 'abcdfg',
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (char == ':') {
      final r = size.height * 0.06;
      final paint = Paint()..color = activeColor;
      canvas.drawCircle(Offset(size.width / 2, size.height * 0.33), r, paint);
      canvas.drawCircle(Offset(size.width / 2, size.height * 0.67), r, paint);
      return;
    }

    final h = size.height;
    final w = size.width;
    final t = h * 0.11;
    final g = t * 0.35;
    final onSegs = _segMap[char] ?? '';

    final rects = <String, RRect>{
      'a': RRect.fromRectAndRadius(
        Rect.fromLTWH(t / 2 + g, 0, w - t - 2 * g, t),
        Radius.circular(t / 2),
      ),
      'd': RRect.fromRectAndRadius(
        Rect.fromLTWH(t / 2 + g, h - t, w - t - 2 * g, t),
        Radius.circular(t / 2),
      ),
      'g': RRect.fromRectAndRadius(
        Rect.fromLTWH(t / 2 + g, h / 2 - t / 2, w - t - 2 * g, t),
        Radius.circular(t / 2),
      ),
      'f': RRect.fromRectAndRadius(
        Rect.fromLTWH(0, t / 2 + g, t, h / 2 - t - g),
        Radius.circular(t / 2),
      ),
      'b': RRect.fromRectAndRadius(
        Rect.fromLTWH(w - t, t / 2 + g, t, h / 2 - t - g),
        Radius.circular(t / 2),
      ),
      'e': RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h / 2 + g, t, h / 2 - t - g),
        Radius.circular(t / 2),
      ),
      'c': RRect.fromRectAndRadius(
        Rect.fromLTWH(w - t, h / 2 + g, t, h / 2 - t - g),
        Radius.circular(t / 2),
      ),
    };

    for (final entry in rects.entries) {
      final isOn = onSegs.contains(entry.key);
      canvas.drawRRect(
        entry.value,
        Paint()..color = activeColor.withValues(alpha: isOn ? 1.0 : 0.09),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LedCharPainter oldDelegate) =>
      oldDelegate.char != char || oldDelegate.activeColor != activeColor;
}

/// LED 숫자 아이콘: 7세그먼트 '12'를 [color]로. 숫자 보기(카운트다운)를 나타낸다.
class LedDigitsIcon extends StatelessWidget {
  const LedDigitsIcon({super.key, required this.color, this.size = 16});

  final Color color;

  /// 숫자 높이
  final double size;

  @override
  Widget build(BuildContext context) {
    final w = size * 0.5;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, ch) in ['1', '2'].indexed) ...[
          if (i > 0) SizedBox(width: size * 0.14),
          CustomPaint(
            size: Size(w, size),
            painter: _LedCharPainter(char: ch, activeColor: color),
          ),
        ],
      ],
    );
  }
}
