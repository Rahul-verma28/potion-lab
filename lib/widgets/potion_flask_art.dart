import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/motion.dart';
import '../theme/game_theme.dart';
import '../theme/palette.dart';

/// Custom-painted brass-mounted apothecary flask with layered glowing potion,
/// bubbles, cork, and playful tap-to-fizz bounce.
class PotionFlaskArt extends StatefulWidget {
  const PotionFlaskArt({super.key, this.size = 156, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  State<PotionFlaskArt> createState() => _PotionFlaskArtState();
}

class _PotionFlaskArtState extends State<PotionFlaskArt>
    with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final AnimationController _boing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    if (!Motion.reduce) _idle.repeat();
  }

  @override
  void dispose() {
    _idle.dispose();
    _boing.dispose();
    super.dispose();
  }

  void _tap() {
    if (!Motion.reduce) _boing.forward(from: 0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.reduce && _idle.isAnimating) {
      _idle.stop();
    } else if (!Motion.reduce && !_idle.isAnimating) {
      _idle.repeat();
    }
    return GestureDetector(
      onTap: widget.onTap == null ? null : _tap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_idle, _boing]),
        builder: (context, _) {
          final t = Motion.reduce ? 0.0 : _idle.value;
          final b = _boing.value;
          final squash = b > 0 && b < 1
              ? 1.0 + 0.14 * math.sin(b * math.pi * 2) * (1 - b)
              : 1.0;
          final bob = Motion.reduce ? 0.0 : math.sin(t * 2 * math.pi) * 3.5;
          return Transform.translate(
            offset: Offset(0, bob),
            child: Transform.scale(
              scaleX: squash,
              scaleY: 2.0 - squash,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  painter: _FlaskPainter(phase: t, fizz: b > 0 && b < 1 ? 1.0 : 0.0),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FlaskPainter extends CustomPainter {
  const _FlaskPainter({required this.phase, required this.fizz});

  final double phase;
  final double fizz;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.56;
    final bulbR = size.width * 0.32;

    // Warm candlelight halo behind the flask.
    final haloRect =
        Rect.fromCircle(center: Offset(cx, cy), radius: bulbR * 1.5);
    canvas.drawCircle(
      Offset(cx, cy),
      bulbR * 1.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            GameThemeData.potionLab.ambientWarm.withValues(alpha: 0.38),
            GameThemeData.potionLab.accent.withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(haloRect),
    );

    // Sculpted brass stand beneath the flask.
    final baseY = cy + bulbR * 0.98;
    final standPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF3C876), Color(0xFFA7712A)],
      ).createShader(Rect.fromCenter(
          center: Offset(cx, baseY), width: bulbR * 1.4, height: 18));
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, baseY + 6), width: bulbR * 1.5, height: 10),
      Paint()..color = const Color(0x55000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, baseY), width: bulbR * 1.28, height: 10),
        const Radius.circular(5),
      ),
      standPaint,
    );

    // Cork stopper with gold wax seal.
    final neckTop = cy - bulbR * 1.42;
    final neckW = bulbR * 0.54;
    final corkRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, neckTop - bulbR * 0.15),
        width: neckW * 0.84,
        height: bulbR * 0.34,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      corkRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE5B172), Color(0xFF9C5E2A)],
        ).createShader(corkRect.outerRect),
    );

    final flaskPath = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: bulbR))
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTRB(
            cx - neckW / 2, neckTop, cx + neckW / 2, cy - bulbR * 0.55),
        const Radius.circular(6),
      ));

    canvas.drawPath(flaskPath, Paint()..color = const Color(0x44101614));

    // Clipped layered elixir inside the bulb.
    canvas.save();
    canvas.clipPath(
      Path()
        ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: bulbR - 4)),
    );

    final wave = math.sin(phase * 2 * math.pi) * (4 + fizz * 5);
    final colors = [kUnitColors[8], kUnitColors[2], kUnitColors[0]];
    for (var i = 0; i < 3; i++) {
      final topY = cy + bulbR * (0.42 - i * 0.28) + (i == 2 ? wave : 0);
      final band = Path()
        ..moveTo(cx - bulbR - 8, topY)
        ..quadraticBezierTo(
          cx,
          topY + (i == 2 ? -wave * 1.4 : 4),
          cx + bulbR + 8,
          topY,
        )
        ..lineTo(cx + bulbR + 8, cy + bulbR + 8)
        ..lineTo(cx - bulbR - 8, cy + bulbR + 8)
        ..close();
      canvas.drawPath(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors[i],
              Color.lerp(colors[i], Colors.black, 0.25)!,
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: bulbR)),
      );
    }

    final bubbleCount = fizz > 0 ? 12 : 6;
    final bubblePaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (var i = 0; i < bubbleCount; i++) {
      final bx = cx + (((i % 6) - 2.5) * bulbR * 0.25);
      final p = (phase + i * (1 / bubbleCount)) % 1.0;
      final by = cy + bulbR * 0.85 - p * bulbR * 1.15;
      canvas.drawCircle(Offset(bx, by), 2.0 + (i % 3), bubblePaint);
    }
    canvas.restore();

    canvas.drawPath(
      flaskPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.78),
    );
    final lip = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, neckTop),
        width: neckW * 1.32,
        height: bulbR * 0.18,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      lip,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.drawRRect(
      lip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white.withValues(alpha: 0.85),
    );
    // Gold ribbon around neck.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, neckTop + 9), width: neckW * 1.12, height: 6),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFFFCF56),
    );

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: bulbR * 0.76),
      math.pi * 1.08,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _FlaskPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.fizz != fizz;
}

/// Carved wooden & brass title crest replacing plain app title text.
class GameCrestTitle extends StatelessWidget {
  const GameCrestTitle({
    super.key,
    required this.title,
    required this.theme,
    this.fontSize = 30,
  });

  final String title;
  final GameThemeData theme;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.shelfTop, theme.shelfFront, theme.shelfEdge],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.brass, width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x77000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Rivet(color: theme.gold),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              shadows: const [
                Shadow(
                  color: Color(0xAA000000),
                  offset: Offset(0, 2),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _Rivet(color: theme.gold),
        ],
      ),
    );
  }
}

class _Rivet extends StatelessWidget {
  const _Rivet({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.black54, offset: Offset(0, 1))],
      ),
    );
  }
}

/// Custom-painted golden treasure chest emblem for Daily Challenge & Rewards.
class TreasureChestArt extends StatelessWidget {
  const TreasureChestArt({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ChestPainter()),
    );
  }
}

class _ChestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Lower chest wood.
    final base = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.44, w * 0.76, h * 0.44),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      base,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB36F3E), Color(0xFF6B3C1C)],
        ).createShader(base.outerRect),
    );
    // Domed lid.
    final lid = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.10, h * 0.22, w * 0.80, h * 0.26),
      topLeft: Radius.circular(w * 0.26),
      topRight: Radius.circular(w * 0.26),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    canvas.drawRRect(
      lid,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD68D53), Color(0xFF8C4E22)],
        ).createShader(lid.outerRect),
    );
    // Gold straps and clasp.
    final gold = Paint()..color = const Color(0xFFFFD15C);
    canvas.drawRect(Rect.fromLTWH(w * 0.22, h * 0.22, w * 0.10, h * 0.66), gold);
    canvas.drawRect(Rect.fromLTWH(w * 0.68, h * 0.22, w * 0.10, h * 0.66), gold);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.48), width: w * 0.22, height: h * 0.22),
        const Radius.circular(4),
      ),
      gold,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.48),
      w * 0.045,
      Paint()..color = const Color(0xFF4A2A10),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom-painted parchment map scroll icon for Level Map.
class ScrollMapArt extends StatelessWidget {
  const ScrollMapArt({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MapPainter()),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.18, w * 0.72, h * 0.64),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      paper,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6E3BA), Color(0xFFD5B67C)],
        ).createShader(paper.outerRect),
    );
    // Dotted winding route.
    final route = Path()
      ..moveTo(w * 0.28, h * 0.68)
      ..quadraticBezierTo(w * 0.42, h * 0.45, w * 0.54, h * 0.52)
      ..quadraticBezierTo(w * 0.66, h * 0.58, w * 0.72, h * 0.34);
    canvas.drawPath(
      route,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF8C4E22),
    );
    // Destination gem marker.
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.34),
      w * 0.09,
      Paint()..color = const Color(0xFF2D9D78),
    );
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.34),
      w * 0.04,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
