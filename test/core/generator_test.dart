import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/generator.dart';
import 'package:potion_lab/core/solver.dart';

void main() {
  // A spread of levels across all four tiers. The full 1-1000 check is run by
  // tools/build_levels.dart, which writes the shipped asset.
  const sample = [1, 2, 3, 10, 20, 21, 60, 100, 150, 300, 301, 500];

  for (final id in sample) {
    test('level $id is generated, solvable and within its tier', () {
      final level = generateLevel(id);
      expect(level, isNotNull, reason: 'level $id must be generated');
      final lvl = level!;

      final tier = Tier.forLevel(id);
      expect(lvl.colorCount, inInclusiveRange(tier.minColors, tier.maxColors));
      expect(lvl.start.tubeCount, lvl.colorCount + 2);
      expect(lvl.optimal, lessThanOrEqualTo(tier.maxOptimal));
      expect(lvl.optimal, greaterThanOrEqualTo(lvl.colorCount - 1));
      expect(verifyPath(lvl.start, lvl.solution), isTrue);
      expect(lvl.solution.length, lvl.optimal);
      expect(lvl.start.isWon, isFalse);
    });
  }

  test('generation is deterministic for the same level number', () {
    final a = generateLevel(42)!;
    final c = generateLevel(42)!;
    expect(a.start, c.start);
    expect(a.optimal, c.optimal);
    expect(a.solution.length, c.solution.length);
  });

  test('frozen units start at level 25 and not before', () {
    final early = generateLevel(24)!;
    expect(early.start.tubes.any((t) => t.frozen), isFalse);
    final late = generateLevel(400)!;
    expect(late.start.tubes.any((t) => t.frozen), isTrue);
  });

  test('solver optimal matches the stored solution length on a level', () {
    final level = generateLevel(5)!;
    final r = solve(level.start);
    expect(r.optimal, level.optimal);
  });
}
