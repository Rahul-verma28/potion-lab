import 'package:flutter/material.dart';

import '../theme/game_theme.dart';

/// Tactile carved game panel with a subtle 3D bottom lip, top highlight bevel,
/// and warm metallic/wood rim. Replaces flat translucent boxes.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.theme,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 20,
    this.elevated = false,
    this.borderColor,
    this.depth = 4,
  });

  final GameThemeData theme;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool elevated;
  final Color? borderColor;
  final double depth;

  @override
  Widget build(BuildContext context) {
    final bg = elevated ? theme.surfaceElevated : theme.surface;
    final lip = Color.lerp(bg, Colors.black, 0.45)!;
    final top = Color.lerp(bg, Colors.white, 0.06)!;
    final rim = borderColor ?? theme.panelBorder;

    return Container(
      decoration: BoxDecoration(
        color: lip,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: depth),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bg],
          ),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: rim, width: 1.5),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(radius),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
