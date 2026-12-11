import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/board.dart';

Board b(List<List<int>> tubes, {List<int> frozen = const []}) => Board([
      for (var i = 0; i < tubes.length; i++)
        Tube(tubes[i], frozen: frozen.contains(i)),
    ]);

void main() {
  group('legal pours', () {
    test('pour into an empty tube moves the whole top run', () {
      final board = b([
        [0, 1, 1, 1],
        [],
      ]);
      final r = board.pour(0, 1);
      expect(r.isLegal, isTrue);
      expect(r.move, const Move(0, 1, 3));
      expect(r.board!.tubes[0].units, [0]);
      expect(r.board!.tubes[1].units, [1, 1, 1]);
    });

    test('pour onto matching top is maximal', () {
      final board = b([
        [2, 0, 0, 0],
        [1, 0],
      ]);
      // Top run of tube 0 is 3 zeros; tube 1 has room for 2 more units.
      final r = board.pour(0, 1);
      expect(r.move!.count, 2);
      expect(r.board!.tubes[0].units, [2, 0]);
      expect(r.board!.tubes[1].units, [1, 0, 0, 0]);
    });

    test('a pour that fits the whole run moves all of it', () {
      final board = b([
        [3, 0, 0],
        [0],
      ]);
      final r = board.pour(0, 1);
      expect(r.move!.count, 2);
      expect(r.board!.tubes[0].units, [3]);
      expect(r.board!.tubes[1].units, [0, 0, 0]);
    });

    test('pour into empty tube is legal even when source is one color', () {
      final board = b([
        [4, 4, 4, 4],
        [],
      ]);
      expect(board.pour(0, 1).isLegal, isTrue);
    });
  });

  group('illegal pours', () {
    test('same tube', () {
      expect(b([[0], []]).pour(0, 0).reason, IllegalReason.sameTube);
    });

    test('out of range', () {
      expect(b([[0], []]).pour(0, 5).reason, IllegalReason.outOfRange);
      expect(b([[0], []]).pour(-1, 0).reason, IllegalReason.outOfRange);
    });

    test('source empty', () {
      expect(b([[], [0]]).pour(0, 1).reason, IllegalReason.sourceEmpty);
    });

    test('color mismatch', () {
      expect(b([[0], [1]]).pour(0, 1).reason, IllegalReason.colorMismatch);
    });

    test('target full', () {
      final board = b([
        [0],
        [1, 1, 1, 1],
      ]);
      // Same top color would be needed; a full tube with matching top
      // is still "full".
      final same = b([
        [1],
        [0, 0, 0, 0],
      ]);
      expect(same.pour(0, 1).reason, IllegalReason.targetFull);
      expect(board.pour(0, 1).reason, IllegalReason.targetFull);
    });

    test('frozen source cannot move', () {
      final board = b([
        [0, 1],
        [],
      ], frozen: [0]);
      expect(board.pour(0, 1).reason, IllegalReason.sourceFrozen);
    });

    test('invalid tap leaves the board unchanged', () {
      final board = b([
        [0],
        [1],
      ]);
      final r = board.pour(0, 1);
      expect(r.isLegal, isFalse);
      expect(r.board, isNull);
    });
  });

  group('frozen units', () {
    test('a pour landing on a frozen tube thaws it', () {
      final board = b([
        [0],
        [0, 1],
      ], frozen: [1]);
      // Tube 1 top is 1, so pour tube 0 (color 0) cannot land there.
      expect(board.pour(0, 1).isLegal, isFalse);

      final board2 = b([
        [1],
        [0, 1],
      ], frozen: [1]);
      final r = board2.pour(0, 1);
      expect(r.isLegal, isTrue);
      expect(r.board!.tubes[1].frozen, isFalse);
    });
  });

  group('win and stuck detection', () {
    test('solved board is won', () {
      expect(b([
        [0, 0, 0, 0],
        [1, 1, 1, 1],
        [],
      ]).isWon, isTrue);
    });

    test('a color split across two tubes is not won', () {
      expect(b([
        [0, 0, 0],
        [0, 1, 1, 1],
      ]).isWon, isFalse);
    });

    test('two tubes of the same color are not won', () {
      expect(b([
        [0, 0],
        [0, 0],
        [1, 1, 1, 1],
      ]).isWon, isFalse);
    });

    test('no legal move is detected as stuck', () {
      final stuck = b([
        [0, 1, 0, 1],
        [1, 0, 1, 0],
      ]);
      expect(stuck.hasLegalMove, isFalse);
      expect(stuck.isWon, isFalse);
    });
  });
}
