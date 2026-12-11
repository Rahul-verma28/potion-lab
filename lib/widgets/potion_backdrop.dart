import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/motion.dart';
import '../services/app_services.dart';
import '../theme/game_theme.dart';

/// Atmospheric workshop / courtyard / grotto backdrop with architectural
/// silhouettes, warm candlelight pools, and gentle dust motes.
class PotionBackdrop extends StatefulWidget {
  const PotionBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<PotionBackdrop> createState() => _PotionBackdropState();
}

class _PotionBackdropState extends State<PotionBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  @override
  void initState() {
    super.initState();
    if (!Motion.reduce) _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.instance.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        if (Motion.reduce && _ctrl.isAnimating) {
          _ctrl.stop();
        } else if (!Motion.reduce && !_ctrl.isAnimating) {
          _ctrl.repeat();
        }
        final theme = GameThemeData.byId(settings.selectedTheme);
        return Theme(
          data: Theme.of(context).copyWith(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: theme.accent,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: Colors.transparent,
            snackBarTheme: SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              backgroundColor: theme.surfaceElevated,
              contentTextStyle: TextStyle(
                color: theme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.panelBorder, width: 1.4),
              ),
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: theme.backgroundGradient),
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _ctrl,
                    builder: (context, _) => CustomPaint(
                      painter: _ScenePainter(
                        theme: theme,
                        phase: Motion.reduce ? 0.2 : _ctrl.value,
                      ),
                    ),
                  ),
                ),
                widget.child,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({required this.theme, required this.phase});

  final GameThemeData theme;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle arched workshop window / alcove silhouette in background.
    final archPaint = Paint()..color = Colors.black.withValues(alpha: 0.16);
    final archW = size.width * 0.76;
    final archH = size.height * 0.68;
    final archRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.56),
      width: archW,
      height: archH,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        archRect,
        topLeft: Radius.circular(archW * 0.48),
        topRight: Radius.circular(archW * 0.48),
        bottomLeft: const Radius.circular(18),
        bottomRight: const Radius.circular(18),
      ),
      archPaint,
    );

    // Warm candlelight / lantern pools.
    final warmCenter = Offset(
      size.width * (0.24 + 0.04 * math.sin(phase * 2 * math.pi)),
      size.height * 0.22,
    );
    _drawGlow(
      canvas,
      warmCenter,
      size.width * 0.65,
      theme.ambientWarm.withValues(alpha: 0.16),
    );
    _drawGlow(
      canvas,
      Offset(size.width * 0.82, size.height * 0.76),
      size.width * 0.55,
      theme.ambientCool.withValues(alpha: 0.14),
    );

    // Theme-specific subtle architectural props.
    if (theme.id == 'oasis_lanterns') {
      _drawHangingLantern(canvas, Offset(size.width * 0.15, 0), 92, phase);
      _drawHangingLantern(
          canvas, Offset(size.width * 0.86, 0), 68, phase + 0.35);
    } else if (theme.id == 'crystal_gems') {
      _drawCrystalCluster(canvas, Offset(0, size.height), 1.0);
      _drawCrystalCluster(canvas, Offset(size.width, size.height), -1.0);
    } else {
      _drawWoodBeams(canvas, size);
    }

    // Soft floating dust motes catching light.
    final motePaint = Paint();
    for (var i = 0; i < 16; i++) {
      final seedX = ((i * 67 + 23) % 100) / 100.0;
      final seedY = ((i * 43 + 11) % 100) / 100.0;
      final t = (seedY - phase * (1 + i % 2)) % 1.0;
      final y = (t < 0 ? t + 1 : t) * size.height;
      final x = seedX * size.width + math.sin(phase * 2 * math.pi + i) * 9;
      final alpha =
          0.16 + 0.32 * (0.5 + 0.5 * math.sin(phase * 4 * math.pi + i * 1.3));
      motePaint.color = theme.sparkle.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), 1.2 + (i % 3) * 0.65, motePaint);
    }

    // Subtle dark vignette around edges to focus eyes on center play area.
    final vignette = Paint()
      ..shader = RadialGradient(
        radius: 1.05,
        colors: [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.36),
        ],
        stops: const [0.58, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  void _drawWoodBeams(Canvas canvas, Size size) {
    final beam = Paint()..color = Colors.black.withValues(alpha: 0.18);
    canvas.drawRect(Rect.fromLTWH(0, 0, 14, size.height), beam);
    canvas.drawRect(Rect.fromLTWH(size.width - 14, 0, 14, size.height), beam);
  }

  void _drawHangingLantern(
      Canvas canvas, Offset anchor, double drop, double p) {
    final sway = math.sin(p * 2 * math.pi) * 4;
    final center = Offset(anchor.dx + sway, anchor.dy + drop);
    canvas.drawLine(
      anchor,
      center - const Offset(0, 14),
      Paint()
        ..color = theme.brass.withValues(alpha: 0.45)
        ..strokeWidth = 2,
    );
    _drawGlow(canvas, center, 44, theme.ambientWarm.withValues(alpha: 0.22));
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 18, height: 24),
      const Radius.circular(6),
    );
    canvas.drawRRect(
        body, Paint()..color = theme.ambientWarm.withValues(alpha: 0.72));
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = theme.brass.withValues(alpha: 0.8),
    );
  }

  void _drawCrystalCluster(Canvas canvas, Offset corner, double dir) {
    final p = Path()
      ..moveTo(corner.dx, corner.dy)
      ..lineTo(corner.dx + dir * 24, corner.dy - 110)
      ..lineTo(corner.dx + dir * 54, corner.dy - 65)
      ..lineTo(corner.dx + dir * 72, corner.dy)
      ..close();
    canvas.drawPath(
        p, Paint()..color = theme.ambientWarm.withValues(alpha: 0.12));
  }

  void _drawGlow(Canvas canvas, Offset center, double radius, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.theme.id != theme.id;
}
