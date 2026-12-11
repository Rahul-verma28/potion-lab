import 'dart:math';

import 'generator.dart';
import 'solver.dart';

/// Builds the Daily Challenge puzzle for [day] on the device (spec section 4).
///
/// The layout is seeded by the date, so everyone gets the same puzzle that day.
/// Each candidate is solver-checked, and generation stops after [budget]. A null
/// result means the caller should fall back to a pre-generated pool.
Level? generateDaily(DateTime day, {Duration budget = const Duration(seconds: 2)}) {
  final sw = Stopwatch()..start();
  final key = day.year * 10000 + day.month * 100 + day.day;
  for (var attempt = 0; attempt < 500; attempt++) {
    final remaining = budget - sw.elapsed;
    if (remaining <= Duration.zero) break;
    final rng = Random(key * 131 + attempt * 7919 + 5);
    final colors = 6 + rng.nextInt(3); // medium difficulty: 6 to 8 colors
    final start = scrambledBoard(
      rng: rng,
      colorCount: colors,
      scrambleSteps: 80,
      frozenCount: 0,
    );
    if (start.isWon) continue;

    final slice = remaining < const Duration(milliseconds: 400)
        ? remaining
        : const Duration(milliseconds: 400);
    final result = solve(start, budget: slice);
    if (!result.solved) continue;
    final optimal = result.optimal!;
    if (optimal < colors - 1 || optimal > 80) continue;
    return Level(
      id: 0,
      colorCount: colors,
      start: start,
      optimal: optimal,
      solution: result.path,
    );
  }
  return null;
}

/// Index into the pre-generated fallback pool for [day]. The pool is the
/// shipped level asset, so the same day always maps to the same level.
int fallbackLevelIdFor(DateTime day, int poolSize) {
  final key = day.year * 10000 + day.month * 100 + day.day;
  return (key % poolSize) + 1;
}
