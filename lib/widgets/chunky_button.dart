import 'package:flutter/material.dart';

/// 3D-style glossy game button: 20 dp corners, a 5 dp bottom press depth
/// that sinks on touch, top specular highlight, and a 48 dp minimum tap target.
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.icon,
    this.semanticsLabel,
    this.minHeight = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final IconData? icon;
  final String? semanticsLabel;
  final double minHeight;

  static const double depth = 5;
  static const double radius = 20;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final base = widget.color ?? Theme.of(context).colorScheme.primary;
    final face = enabled ? base : const Color(0xFF5A566B);
    final faceTop = Color.lerp(face, Colors.white, 0.2)!;
    final edge = Color.lerp(face, Colors.black, 0.42)!;
    final pressed = _down && enabled;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel ?? widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed!();
              }
            : null,
        onTapCancel: () => setState(() => _down = false),
        child: Padding(
          // Room for the depth so the button does not clip when it moves.
          padding: const EdgeInsets.only(bottom: ChunkyButton.depth),
          child: Stack(
            children: [
              // Bottom edge: the 3D lip that the face sinks onto.
              Positioned.fill(
                top: ChunkyButton.depth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: edge,
                    borderRadius: BorderRadius.circular(ChunkyButton.radius),
                    boxShadow: enabled
                        ? [
                            BoxShadow(
                              color: base.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 70),
                margin: EdgeInsets.only(
                  top: pressed ? ChunkyButton.depth : 0,
                  bottom: pressed ? 0 : ChunkyButton.depth,
                ),
                constraints: BoxConstraints(minHeight: widget.minHeight),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [faceTop, face],
                  ),
                  borderRadius: BorderRadius.circular(ChunkyButton.radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: enabled ? 0.35 : 0.12),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: Colors.white, size: 24),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          shadows: [
                            Shadow(
                              color: Color(0x55000000),
                              offset: Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
