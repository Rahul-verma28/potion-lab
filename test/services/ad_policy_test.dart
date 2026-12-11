import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/services/ad_policy.dart';

void main() {
  final now = DateTime(2026, 12, 10, 12);

  bool show(AdPolicy p, {int level = 9, DateTime? last, int today = 0, DateTime? at}) =>
      p.shouldShowInterstitial(
        completedLevel: level,
        now: at ?? now,
        lastShown: last,
        shownToday: today,
      );

  test('no interstitials in the first five levels', () {
    const p = AdPolicy();
    for (var level = 1; level <= 5; level++) {
      expect(show(p, level: level, at: now), isFalse, reason: 'level $level');
    }
  });

  test('from level 6 on, only every third level', () {
    const p = AdPolicy();
    expect(show(p, level: 6), isTrue);
    expect(show(p, level: 7), isFalse);
    expect(show(p, level: 8), isFalse);
    expect(show(p, level: 9), isTrue);
  });

  test('at least 90 seconds between interstitials', () {
    const p = AdPolicy();
    final last = now.subtract(const Duration(seconds: 60));
    expect(show(p, level: 9, last: last), isFalse);
    final longAgo = now.subtract(const Duration(seconds: 91));
    expect(show(p, level: 9, last: longAgo), isTrue);
  });

  test('at most ten interstitials per day', () {
    const p = AdPolicy();
    expect(show(p, level: 9, today: 9), isTrue);
    expect(show(p, level: 9, today: 10), isFalse);
  });

  test('removing ads turns interstitials off', () {
    const p = AdPolicy(adsRemoved: true);
    expect(show(p, level: 9), isFalse);
  });
}
