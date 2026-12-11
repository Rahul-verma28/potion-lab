import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/services/progress.dart';

void main() {
  test('a new player can only open level 1', () {
    final p = Progress();
    expect(p.isUnlocked(1), isTrue);
    expect(p.isUnlocked(2), isFalse);
    expect(p.currentLevel, 1);
  });

  test('completing a level pays 10 plus 5 per star and unlocks the next', () {
    final p = Progress();
    expect(p.completeLevel(1, 3), 25);
    expect(p.coins, 25);
    expect(p.isUnlocked(2), isTrue);
    expect(p.isUnlocked(3), isFalse);
    expect(p.currentLevel, 2);
  });

  test('every 10th level pays a 50-coin milestone', () {
    final p = Progress(highestCompleted: 9);
    expect(p.completeLevel(10, 1), 10 + 5 + 50);
  });

  test('best stars only go up', () {
    final p = Progress();
    p.completeLevel(1, 2);
    p.completeLevel(1, 1);
    expect(p.bestStars(1), 2);
    p.completeLevel(1, 3);
    expect(p.bestStars(1), 3);
  });

  test('daily streak counts consecutive days and survives until tomorrow', () {
    final p = Progress();
    final d1 = DateTime(2026, 12, 1);
    final d2 = DateTime(2026, 12, 2);
    final d3 = DateTime(2026, 12, 3);
    p.completeDaily(Progress.dayKey(d1), d1);
    p.completeDaily(Progress.dayKey(d2), d2);
    expect(p.streakEndingOn(d2), 2);
    // Not played yet on d3: the streak still counts through yesterday.
    expect(p.streakEndingOn(d3), 2);
    p.completeDaily(Progress.dayKey(d3), d3);
    expect(p.streakEndingOn(d3), 3);
  });

  test('a missed day breaks the streak', () {
    final p = Progress();
    final d1 = DateTime(2026, 12, 1);
    final d3 = DateTime(2026, 12, 3);
    p.completeDaily(Progress.dayKey(d1), d1);
    expect(p.streakEndingOn(d3), 0);
  });

  test('a 7-day streak pays its bonus once', () {
    final p = Progress();
    var bonus = 0;
    for (var i = 0; i < 7; i++) {
      final d = DateTime(2026, 12, 1 + i);
      bonus += p.completeDaily(Progress.dayKey(d), d);
    }
    expect(bonus, 50);
    // Replaying the same day pays nothing.
    final last = DateTime(2026, 12, 7);
    expect(p.completeDaily(Progress.dayKey(last), last), 0);
  });

  test('the daily chest pays 5 to 25 coins once per day', () {
    final p = Progress();
    final rng = math.Random(9);
    final paid = p.claimChest('2026-12-10', rng);
    expect(paid, inInclusiveRange(5, 25));
    expect(p.claimChest('2026-12-10', rng), 0);
    expect(p.claimChest('2026-12-11', rng), inInclusiveRange(5, 25));
  });

  test('progress survives an encode and decode round trip', () {
    final p = Progress();
    p.completeLevel(1, 3);
    p.completeLevel(2, 2);
    p.onboardingDone = true;
    final again = Progress.decode(p.encode());
    expect(again.coins, p.coins);
    expect(again.bestStars(2), 2);
    expect(again.highestCompleted, 2);
    expect(again.onboardingDone, isTrue);
  });

  test('memory store saves and reloads', () async {
    final store = MemoryProgressStore();
    final p = Progress()..completeLevel(1, 1);
    await store.save(p);
    final loaded = await store.load();
    expect(loaded.highestCompleted, 1);
    expect(loaded.coins, p.coins);
  });
}
