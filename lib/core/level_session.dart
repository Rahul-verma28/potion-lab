/// Play state for one level: selection, pours, undo, hint, restart and the
/// win / no-moves checks. Pure Dart so it can be unit-tested.
library;

import 'board.dart';
import 'generator.dart';
import 'solver.dart';

/// Free allowances per level (spec section 9). They reset on every new level.
const int kFreeUndos = 3;
const int kFreeHints = 1;
const int kFreeAddTubes = 1;

/// Outcome of a tap on a tube.
enum TapOutcome {
  /// Tube selected (lifted).
  selected,
  /// A pour happened.
  poured,
  /// The tap was invalid; the caller should shake and buzz.
  invalid,
  /// The selection was cleared (tapped the selected tube again).
  deselected,
  /// Nothing happened (e.g. the level is already over).
  ignored,
}

class TapResult {
  const TapResult(this.outcome, {this.move, this.reason});
  final TapOutcome outcome;
  final Move? move;
  final IllegalReason? reason;
}

enum LevelStatus { playing, won, noMoves }

class LevelSession {
  LevelSession(this.level)
      : _board = level.start,
        _history = <_Snapshot>[];

  final Level level;

  Board _board;
  final List<_Snapshot> _history;
  int _moves = 0;
  int _selected = -1;
  int _undosLeft = kFreeUndos;
  int _hintsLeft = kFreeHints;
  int _addTubesLeft = kFreeAddTubes;
  LevelStatus _status = LevelStatus.playing;

  // Hint support: states along the stored solution, built lazily.
  List<Board>? _solutionStates;

  Board get board => _board;
  int get moves => _moves;
  int get selected => _selected;
  int get undosLeft => _undosLeft;
  int get hintsLeft => _hintsLeft;
  int get addTubesLeft => _addTubesLeft;
  LevelStatus get status => _status;
  bool get canUndo => _history.isNotEmpty && _status == LevelStatus.playing;

  /// Stars from the spec: 3 if moves <= optimal+2, 2 if <= optimal+6, else 1.
  int get stars {
    if (_status != LevelStatus.won) return 0;
    if (_moves <= level.optimal + 2) return 3;
    if (_moves <= level.optimal + 6) return 2;
    return 1;
  }

  /// Handles a tap on tube [index].
  TapResult tap(int index) {
    if (_status != LevelStatus.playing) {
      return const TapResult(TapOutcome.ignored);
    }
    if (index < 0 || index >= _board.tubeCount) {
      return const TapResult(TapOutcome.ignored);
    }
    if (_selected == -1) {
      if (_board.tubes[index].isEmpty) {
        return const TapResult(TapOutcome.invalid,
            reason: IllegalReason.sourceEmpty);
      }
      _selected = index;
      return const TapResult(TapOutcome.selected);
    }
    if (index == _selected) {
      _selected = -1;
      return const TapResult(TapOutcome.deselected);
    }
    final from = _selected;
    final result = _board.pour(from, index);
    if (!result.isLegal) {
      // Invalid target: cancel the selection so the player can start over.
      _selected = -1;
      return TapResult(TapOutcome.invalid, reason: result.reason);
    }
    _history.add(_Snapshot(_board, _moves));
    _board = result.board!;
    _moves++;
    _selected = -1;
    _updateStatus();
    return TapResult(TapOutcome.poured, move: result.move);
  }

  void _updateStatus() {
    if (_board.isWon) {
      _status = LevelStatus.won;
    } else if (!_board.hasLegalMove) {
      _status = LevelStatus.noMoves;
    }
  }

  /// Reverts the last pour. Uses a free undo, or [useAd] when the player
  /// watched a rewarded ad instead.
  /// Returns false when there is nothing to undo or no allowance is left.
  bool undo({bool useAd = false}) {
    if (!canUndo) return false;
    if (_undosLeft <= 0 && !useAd) return false;
    if (_undosLeft > 0 && !useAd) _undosLeft--;
    final snap = _history.removeLast();
    _board = snap.board;
    _moves = snap.moves;
    _selected = -1;
    _status = LevelStatus.playing;
    return true;
  }

  /// Adds one empty tube (once per level, by coins or ad).
  bool addTube({bool useAd = false}) {
    if (_status != LevelStatus.playing && _status != LevelStatus.noMoves) {
      return false;
    }
    if (!useAd) {
      // Uses the free allowance; otherwise the caller must have paid coins.
      if (_addTubesLeft <= 0) return false;
      _addTubesLeft--;
    }
    _board = Board([
      ..._board.tubes,
      const Tube([]),
    ], capacity: _board.capacity);
    _selected = -1;
    _status = LevelStatus.playing;
    _updateStatus();
    return true;
  }

  /// Uses a free hint (or [useAd]) and returns the suggested pour.
  /// Returns null when no allowance is left or no hint can be found.
  Move? hint({bool useAd = false}) {
    if (_status != LevelStatus.playing) return null;
    if (_hintsLeft <= 0 && !useAd) return null;
    final next = _nextHint();
    if (next == null) return null;
    if (!useAd) _hintsLeft--;
    return next;
  }

  /// The next move on the stored solution if the player is on it; otherwise a
  /// fresh solver run from the current board.
  Move? _nextHint() {
    _solutionStates ??= _statesAlong(level.start, level.solution);
    final states = _solutionStates!;
    for (var i = 0; i < states.length; i++) {
      if (states[i] == _board) {
        return i < level.solution.length ? level.solution[i] : null;
      }
    }
    final r = solve(_board, budget: const Duration(seconds: 2));
    return r.solved && r.path.isNotEmpty ? r.path.first : null;
  }

  /// Restarts the level. Free and unlimited.
  void restart() {
    _board = level.start;
    _history.clear();
    _moves = 0;
    _selected = -1;
    _status = LevelStatus.playing;
    _undosLeft = kFreeUndos;
    _hintsLeft = kFreeHints;
    _addTubesLeft = kFreeAddTubes;
  }

  static List<Board> _statesAlong(Board start, List<Move> solution) {
    final out = <Board>[start];
    var b = start;
    for (final m in solution) {
      b = b.pour(m.from, m.to).board!;
      out.add(b);
    }
    return out;
  }
}

class _Snapshot {
  const _Snapshot(this.board, this.moves);
  final Board board;
  final int moves;
}
