import 'dart:math' as math;

/// Motion settings shared by the game board. Reduce Motion (spec section 7)
/// halves every duration and turns off floating, bokeh and confetti.
class Motion {
  Motion._();

  static bool reduce = false;

  /// Converts a spec duration in milliseconds to seconds, halved when
  /// Reduce Motion is on.
  static double secs(double ms) => (reduce ? ms / 2 : ms) / 1000.0;
}

double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

/// Ease-out with overshoot, used for the tube lift.
double easeOutBack(double t) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  final u = t - 1;
  return 1 + c3 * u * u * u + c1 * u * u;
}

/// Ease-in-out cubic, used for the pour tilt.
double easeInOut(double t) =>
    t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;

/// A small droplet or confetti piece. Reused from a pool, never reallocated
/// during play.
class Particle {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double angle = 0;
  double spin = 0;
  double life = 0;
  double maxLife = 1;
  int color = 0;
  bool alive = false;
}
