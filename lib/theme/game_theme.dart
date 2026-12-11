import 'package:flutter/material.dart';

/// Handcrafted visual palette for each playable world theme.
/// Designed around warm tactile materials (wood, brass, sandstone, stone)
/// rather than flat dark neon.
class GameThemeData {
  const GameThemeData({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.ambientWarm,
    required this.ambientCool,
    required this.shelfTop,
    required this.shelfFront,
    required this.shelfEdge,
    required this.brass,
    required this.surface,
    required this.surfaceElevated,
    required this.panelBorder,
    required this.accent,
    required this.accentSecondary,
    required this.gold,
    required this.sparkle,
    required this.glassTint,
    required this.glassRim,
    required this.textPrimary,
    required this.textMuted,
  });

  final String id;
  final String name;
  final String subtitle;
  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color ambientWarm;
  final Color ambientCool;
  final Color shelfTop;
  final Color shelfFront;
  final Color shelfEdge;
  final Color brass;
  final Color surface;
  final Color surfaceElevated;
  final Color panelBorder;
  final Color accent;
  final Color accentSecondary;
  final Color gold;
  final Color sparkle;
  final Color glassTint;
  final Color glassRim;
  final Color textPrimary;
  final Color textMuted;

  LinearGradient get backgroundGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bgTop, bgMid, bgBottom],
        stops: const [0.0, 0.52, 1.0],
      );

  /// Cozy candlelit apothecary workshop: deep spruce timber, warm amber light,
  /// carved oak shelves, brass fixtures, emerald & warm-gold accents.
  static const potionLab = GameThemeData(
    id: 'potion_lab',
    name: 'Alchemist Study',
    subtitle: 'Oak shelves & warm candlelight',
    bgTop: Color(0xFF1A2624),
    bgMid: Color(0xFF253531),
    bgBottom: Color(0xFF171D1B),
    ambientWarm: Color(0xFFFFAF45),
    ambientCool: Color(0xFF4CC9A4),
    shelfTop: Color(0xFF8C5A3C),
    shelfFront: Color(0xFF633D26),
    shelfEdge: Color(0xFF3D2314),
    brass: Color(0xFFE0A954),
    surface: Color(0xE82A3835),
    surfaceElevated: Color(0xF5334440),
    panelBorder: Color(0x66F5D28C),
    accent: Color(0xFF2D9D78),
    accentSecondary: Color(0xFFE9963E),
    gold: Color(0xFFFFCF56),
    sparkle: Color(0xFFFFE7A3),
    glassTint: Color(0x28FFFDF7),
    glassRim: Color(0xD8E8DFCE),
    textPrimary: Color(0xFFFAF6EE),
    textMuted: Color(0xFFC8C2B4),
  );

  /// Twilight sandstone courtyard with glowing brass lanterns & teal waters.
  static const oasisLanterns = GameThemeData(
    id: 'oasis_lanterns',
    name: 'Oasis Courtyard',
    subtitle: 'Lantern light & sandstone arches',
    bgTop: Color(0xFF1B2740),
    bgMid: Color(0xFF332D47),
    bgBottom: Color(0xFF231B26),
    ambientWarm: Color(0xFFFF9A3D),
    ambientCool: Color(0xFF3EC4B6),
    shelfTop: Color(0xFF9C7254),
    shelfFront: Color(0xFF704E38),
    shelfEdge: Color(0xFF472F20),
    brass: Color(0xFFF0B45A),
    surface: Color(0xE8322D42),
    surfaceElevated: Color(0xF53E3852),
    panelBorder: Color(0x66FFCE8A),
    accent: Color(0xFFE67E35),
    accentSecondary: Color(0xFF2EB5A7),
    gold: Color(0xFFFFD35C),
    sparkle: Color(0xFFFFE5AD),
    glassTint: Color(0x28FFF8EC),
    glassRim: Color(0xD8F2DEC0),
    textPrimary: Color(0xFFFFFBF2),
    textMuted: Color(0xFFD9C9B8),
  );

  /// Sunlit sea-cave grotto with polished mineral ledges & aquamarine glow.
  static const crystalGems = GameThemeData(
    id: 'crystal_gems',
    name: 'Crystal Grotto',
    subtitle: 'Polished stone & sea-glass glow',
    bgTop: Color(0xFF102836),
    bgMid: Color(0xFF173D4F),
    bgBottom: Color(0xFF0E212C),
    ambientWarm: Color(0xFF4AE0D2),
    ambientCool: Color(0xFFEF7A9C),
    shelfTop: Color(0xFF4D6D7D),
    shelfFront: Color(0xFF354E5C),
    shelfEdge: Color(0xFF20323C),
    brass: Color(0xFF93D8E6),
    surface: Color(0xE8173747),
    surfaceElevated: Color(0xF51E4659),
    panelBorder: Color(0x669CE6F5),
    accent: Color(0xFF23A6BD),
    accentSecondary: Color(0xFFE36D94),
    gold: Color(0xFFFFD45A),
    sparkle: Color(0xFFD1F8FF),
    glassTint: Color(0x2AF0FCFF),
    glassRim: Color(0xD8BEEBF5),
    textPrimary: Color(0xFFF5FCFF),
    textMuted: Color(0xFFB5D6E3),
  );

  static const all = <GameThemeData>[
    potionLab,
    oasisLanterns,
    crystalGems,
  ];

  static GameThemeData byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return potionLab;
  }
}
