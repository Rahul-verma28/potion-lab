/// Deterministic level generator (spec section 4).
///
/// Starts from the solved board, applies random legal pours to scramble it,
/// then verifies solvability and the optimal move count with the solver.
/// The same level number always yields the same level on every device.
library;

import 'dart:math';

import 'board.dart';
import 'solver.dart';

/// A fully prepared level.
class Level {
  const Level({
    required this.id,
    required this.colorCount,
    required this.start,
    required this.optimal,
    required this.solution,
  });

  final int id;
  final int colorCount;
  final Board start;

  /// Minimum number of pours (solver-proven).
  final int optimal;

  /// One winning sequence of pours.
  final List<Move> solution;

  int get chapter => (id - 1) ~/ 10 + 1;
}

/// Tier for a level number (spec section 4).
class Tier {
  const Tier(this.minColors, this.maxColors, this.scrambleSteps, this.maxOptimal);

  final int minColors;
  final int maxColors;
  final int scrambleSteps;
  final int maxOptimal;

  static Tier forLevel(int id) {
    if (id <= 20) return const Tier(3, 5, 40, 40);
    if (id <= 100) return const Tier(5, 7, 80, 80);
    if (id <= 300) return const Tier(7, 9, 150, 120);
    return const Tier(9, 12, 220, 160);
  }
}

/// Number of frozen tubes for a level. Frozen units start at level 25.
int frozenTubeCount(int id, Random rng, int tubeCount) {
  if (id < 25) return 0;
  final base = id >= 301 ? 2 : 1;
  final n = base + rng.nextInt(2);
  return n < tubeCount - 2 ? n : tubeCount - 2;
}

/// Builds a scrambled board for [colorCount] colors, using [rng].
Board scrambledBoard({
  required Random rng,
  required int colorCount,
  required int scrambleSteps,
  required int frozenCount,
}) {
  final palette = List<int>.generate(colorCount, (i) => i)..shuffle(rng);
  final tubes = <Tube>[
    for (final c in palette) Tube(List.filled(kTubeCapacity, c)),
    const Tube([]),
    const Tube([]),
  ];
  var board = Board(tubes);

  // Random forward pours from the solved state. Avoid undoing the last move
  // immediately so the scramble actually moves units around.
  // A solved board has no useful forward pours (every move is a no-op or
  // blocked), so the scramble uses partial moves: take k units (1..top run)
  // off a tube and put them on any tube with room. Mixed colors then stack
  // on each other, which the forward rules cannot do from a solved board.
  // Results that are unchanged or already won are skipped. The solver checks
  // solvability for every level afterwards, so no reversibility is assumed.
  for (var step = 0; step < scrambleSteps; step++) {
    final current = board.canonicalKey;
    final actions = <(int, int, int)>[];
    for (var f = 0; f < board.tubeCount; f++) {
      final src = board.tubes[f];
      if (src.isEmpty || src.frozen) continue;
      for (var t = 0; t < board.tubeCount; t++) {
        if (t == f) continue;
        final dst = board.tubes[t];
        final room = kTubeCapacity - dst.length;
        if (room <= 0) continue;
        final maxK = src.topRun < room ? src.topRun : room;
        for (var k = 1; k <= maxK; k++) {
          final next = _partialPour(board, f, t, k);
          if (next.isWon || next.canonicalKey == current) continue;
          actions.add((f, t, k));
        }
      }
    }
    if (actions.isEmpty) break;
    final a = actions[rng.nextInt(actions.length)];
    board = _partialPour(board, a.$1, a.$2, a.$3);
  }

  if (frozenCount > 0) {
    final candidates = <int>[
      for (var i = 0; i < board.tubeCount; i++)
        if (board.tubes[i].length > 0) i,
    ]..shuffle(rng);
    final chosen = candidates.take(frozenCount).toSet();
    board = Board([
      for (var i = 0; i < board.tubeCount; i++)
        Tube(board.tubes[i].units, frozen: chosen.contains(i)),
    ]);
  }
  return board;
}

/// Moves [count] top units from [from] to [to] (not necessarily maximal).
/// Only used by the scrambler; gameplay always uses [Board.pour].
Board _partialPour(Board board, int from, int to, int count) {
  final src = board.tubes[from];
  final dst = board.tubes[to];
  final color = src.top;
  final tubes = List<Tube>.of(board.tubes);
  tubes[from] = Tube(src.units.sublist(0, src.length - count),
      frozen: src.frozen);
  tubes[to] = Tube([...dst.units, ...List.filled(count, color)]);
  return Board(tubes, capacity: board.capacity);
}

/// Generates level [id]. Returns null when no acceptable level was found
/// within [maxAttempts] (should not happen for the shipped range).
Level? generateLevel(
  int id, {
  int maxAttempts = 60,
  Duration solveBudget = const Duration(seconds: 4),
}) {
  final tier = Tier.forLevel(id);
  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    final rng = Random(id * 100003 + attempt * 7919 + 1);
    final colors =
        tier.minColors + rng.nextInt(tier.maxColors - tier.minColors + 1);
    final tubeCount = colors + 2;
    final frozenCount = frozenTubeCount(id, rng, tubeCount);
    final start = scrambledBoard(
      rng: rng,
      colorCount: colors,
      scrambleSteps: tier.scrambleSteps,
      frozenCount: frozenCount,
    );
    if (start.isWon) continue;

    final result = solve(start, budget: solveBudget);
    if (!result.solved) continue;
    final optimal = result.optimal!;
    // Reject trivial levels (fewer moves than colors) and over-long ones.
    if (optimal < colors - 1) continue;
    if (optimal > tier.maxOptimal) continue;
    if (!verifyPath(start, result.path)) continue;
    return Level(
      id: id,
      colorCount: colors,
      start: start,
      optimal: optimal,
      solution: result.path,
    );
  }
  return null;
}
