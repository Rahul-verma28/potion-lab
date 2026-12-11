import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/board.dart';
import 'package:potion_lab/core/generator.dart';
import 'package:potion_lab/core/solver.dart';

Board b(List<List<int>> tubes) =>
    Board([for (final t in tubes) Tube(t)]);

/// Plain breadth-first search used to cross-check the A* optimum.
int bfsOptimal(Board start) {
  final seen = <String>{start.canonicalKey};
  var frontier = <Board>[start];
  var depth = 0;
  while (frontier.isNotEmpty) {
    final next = <Board>[];
    for (final board in frontier) {
      if (board.isWon) return depth;
      for (final m in board.legalMoves()) {
        final nb = board.pour(m.from, m.to).board!;
        if (seen.add(nb.canonicalKey)) next.add(nb);
      }
    }
    frontier = next;
    depth++;
  }
  return -1;
}

void main() {
  test('already solved board needs zero moves', () {
    final r = solve(b([
      [0, 0, 0, 0],
      [1, 1, 1, 1],
      [],
    ]));
    expect(r.solved, isTrue);
    expect(r.optimal, 0);
  });

  test('solves a one-move puzzle', () {
    final board = b([
      [0, 0, 0],
      [1, 1, 1, 1],
      [0],
    ]);
    final r = solve(board);
    expect(r.optimal, 1);
    expect(verifyPath(board, r.path), isTrue);
  });

  test('unsolvable board reports unsolved', () {
    // Two colors, two tubes, no empty tube: no legal move at all.
    final r = solve(b([
      [0, 1, 0, 1],
      [1, 0, 1, 0],
    ]));
    expect(r.solved, isFalse);
    expect(r.optimal, isNull);
  });

  test('A* optimum matches BFS on small random boards', () {
    for (var seed = 0; seed < 25; seed++) {
      final board = scrambledBoard(
        rng: Random(seed),
        colorCount: 3,
        scrambleSteps: 12,
        frozenCount: 0,
      );
      final expected = bfsOptimal(board);
      final r = solve(board);
      expect(r.solved, isTrue, reason: 'seed $seed should be solvable');
      expect(r.optimal, expected, reason: 'seed $seed optimum mismatch');
      expect(verifyPath(board, r.path), isTrue);
    }
  });
}

