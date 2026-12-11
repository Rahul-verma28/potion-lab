import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/game/motion.dart';

void main() {
  tearDown(() => Motion.reduce = false);

  test('easing functions hit their endpoints', () {
    expect(easeOutBack(0), closeTo(0, 1e-9));
    expect(easeOutBack(1), closeTo(1, 1e-9));
    expect(easeInOut(0), closeTo(0, 1e-9));
    expect(easeInOut(1), closeTo(1, 1e-9));
    expect(easeInOut(0.5), closeTo(0.5, 1e-9));
  });

  test('easeOutBack overshoots past 1 before settling', () {
    var peak = 0.0;
    for (var i = 0; i <= 100; i++) {
      final v = easeOutBack(i / 100);
      if (v > peak) peak = v;
    }
    expect(peak, greaterThan(1));
  });

  test('durations follow the spec when Reduce Motion is off', () {
    expect(Motion.secs(250), closeTo(0.25, 1e-9));
    expect(Motion.secs(80), closeTo(0.08, 1e-9));
  });

  test('Reduce Motion halves every duration', () {
    Motion.reduce = true;
    expect(Motion.secs(250), closeTo(0.125, 1e-9));
    expect(Motion.secs(1500), closeTo(0.75, 1e-9));
  });

  test('clamp01 keeps values in range', () {
    expect(clamp01(-1), 0);
    expect(clamp01(2), 1);
    expect(clamp01(0.4), 0.4);
  });
}
