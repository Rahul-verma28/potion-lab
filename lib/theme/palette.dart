import 'dart:ui';

/// 12 colorblind-friendly unit colors: the Okabe-Ito set (8) plus 4 extras.
/// Check changes with a colorblind simulator before shipping.
const List<Color> kUnitColors = [
  Color(0xFFE69F00), // orange
  Color(0xFF56B4E9), // sky blue
  Color(0xFF009E73), // bluish green
  Color(0xFFF0E442), // yellow
  Color(0xFF0072B2), // blue
  Color(0xFFD55E00), // vermillion
  Color(0xFFCC79A7), // reddish purple
  Color(0xFF4D4D4D), // dark grey (black substitute, not pure black)
  Color(0xFF2EC4B6), // teal
  Color(0xFFFF8FA3), // pink
  Color(0xFF9BD770), // lime
  Color(0xFF8D5524), // brown
];

/// Pattern id for colorblind overlays (spec section 6). Unused until the
/// Settings toggle is wired in.
int patternFor(int colorIndex) => colorIndex % 4;
