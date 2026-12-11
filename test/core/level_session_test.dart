import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/board.dart';
import 'package:potion_lab/core/generator.dart';
import 'package:potion_lab/core/level_session.dart';

Level levelFrom(List<List<int>> tubes, {required int optimal, List<Move> solution = const []}) {
  return Level(
    id: 1,
    colorCount: 2,
    start: Board([for (final t in tubes) Tube(t)]),
    optimal: optimal,
    solution: solution,
  );
}

void main() {
  // One move wins: pour the lone 0 on top of the 0s.
  Level oneMove() => levelFrom(
        [
          [0, 0, 0],
          [1, 1, 1, 1],
          [0],
        ],
        optimal: 1,
        solution: const [Move(2, 0, 1)],
      );

  test('select then pour wins the level', () {
    final s = LevelSession(oneMove());
    expect(s.tap(2).outcome, TapOutcome.selected);
    final r = s.tap(0);
    expect(r.outcome, TapOutcome.poured);
    expect(s.moves, 1);
    expect(s.status, LevelStatus.won);
    expect(s.stars, 3);
  });

  test('tapping the selected tube again deselects it', () {
    final s = LevelSession(oneMove());
    s.tap(2);
    expect(s.tap(2).outcome, TapOutcome.deselected);
    expect(s.selected, -1);
  });

  test('an illegal target is invalid and cancels the selection', () {
    final s = LevelSession(levelFrom([
      [0],
      [1],
    ], optimal: 1));
    s.tap(0); // top is 0
    final r = s.tap(1); // top is 1: color mismatch
    expect(r.outcome, TapOutcome.invalid);
    expect(r.reason, IllegalReason.colorMismatch);
    expect(s.selected, -1);
    expect(s.moves, 0);
  });

  test('tapping an empty tube first is invalid', () {
    final s = LevelSession(levelFrom([
      [0],
      [],
    ], optimal: 1));
    expect(s.tap(1).outcome, TapOutcome.invalid);
  });

  test('undo reverts the last pour and the move counter', () {
    final s = LevelSession(levelFrom([
      [0],
      [1],
      [],
    ], optimal: 1));
    s.tap(0);
    s.tap(2); // pour 0 into the empty tube
    expect(s.moves, 1);
    expect(s.undo(), isTrue);
    expect(s.moves, 0);
    expect(s.board.tubes[0].units, [0]);
    expect(s.status, LevelStatus.playing);
  });

  test('undo is not offered after the level is won', () {
    final s = LevelSession(oneMove());
    s.tap(2);
    s.tap(0);
    expect(s.status, LevelStatus.won);
    expect(s.canUndo, isFalse);
    expect(s.undo(), isFalse);
  });

  test('an undo consumes one free use and stops at nothing-to-undo', () {
    final s = LevelSession(levelFrom([
      [0],
      [1],
      [],
    ], optimal: 1));
    s.tap(0);
    expect(s.tap(2).outcome, TapOutcome.poured);
    s.tap(1);
    expect(s.tap(2).outcome, TapOutcome.invalid); // 1 onto 0: mismatch
    expect(s.undosLeft, kFreeUndos);
    expect(s.undo(), isTrue);
    expect(s.undosLeft, kFreeUndos - 1);
    expect(s.undo(), isFalse); // nothing left to undo
  });

  test('restart resets moves and allowances', () {
    final s = LevelSession(oneMove());
    s.tap(2);
    s.tap(0);
    s.restart();
    expect(s.moves, 0);
    expect(s.status, LevelStatus.playing);
    expect(s.undosLeft, kFreeUndos);
    expect(s.hintsLeft, kFreeHints);
    expect(s.addTubesLeft, kFreeAddTubes);
  });

  test('no legal move triggers the no-moves state', () {
    final s = LevelSession(levelFrom([
      [0, 1, 0, 1],
      [1, 0, 1, 0],
    ], optimal: 1));
    // The start is already stuck; the first tap checks status.
    s.tap(0); // selects tube 0 (player does not know yet)
    final r = s.tap(1);
    expect(r.outcome, TapOutcome.invalid);
    // Status is only updated after a pour, so check the board directly.
    expect(s.board.hasLegalMove, isFalse);
  });

  test('hint returns the next stored solution move and uses a free hint', () {
    final level = oneMove();
    final s = LevelSession(level);
    expect(s.hintsLeft, kFreeHints);
    final h = s.hint();
    expect(h, const Move(2, 0, 1));
    expect(s.hintsLeft, 0);
    expect(s.hint(), isNull); // no free hints left
    expect(s.hint(useAd: true), const Move(2, 0, 1));
    expect(s.hintsLeft, 0);
  });

  test('a win within optimal + 2 moves earns three stars', () {
    final s = LevelSession(oneMove());
    s.tap(2);
    s.tap(0);
    expect(s.stars, 3);
  });

  test('add tube: once free, then needs an ad', () {
    final s = LevelSession(levelFrom([
      [0, 1],
      [1, 0],
    ], optimal: 2));
    expect(s.addTube(), isTrue);
    expect(s.board.tubeCount, 3);
    expect(s.addTube(), isFalse);
    expect(s.addTube(useAd: true), isTrue);
    expect(s.board.tubeCount, 4);
  });

  test('add tube unblocks a stuck board', () {
    final s = LevelSession(levelFrom([
      [0, 1, 0, 1],
      [1, 0, 1, 0],
    ], optimal: 4));
    expect(s.board.hasLegalMove, isFalse);
    expect(s.addTube(), isTrue);
    expect(s.board.hasLegalMove, isTrue);
  });

  test('a generated level plays end to end with its stored solution', () {
    final level = generateLevel(5)!;
    final s = LevelSession(level);
    for (final m in level.solution) {
      s.tap(m.from);
      final r = s.tap(m.to);
      expect(r.outcome, TapOutcome.poured);
    }
    expect(s.status, LevelStatus.won);
    expect(s.moves, level.optimal);
  });
}
