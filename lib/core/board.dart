/// Pure game rules for Potion Lab. No Flutter imports so this runs in
/// unit tests, the solver and the level generator.
library;

/// Units per tube (spec section 3).
const int kTubeCapacity = 4;

/// One tube: units from bottom (index 0) to top, plus the frozen flag.
/// A frozen tube has an ice-tinted bottom unit and cannot be a pour source
/// until a pour lands on it (which thaws it).
class Tube {
  const Tube(this.units, {this.frozen = false});

  final List<int> units;
  final bool frozen;

  bool get isEmpty => units.isEmpty;
  bool get isFull => units.length >= kTubeCapacity;
  int get length => units.length;
  int get top => units.last;

  /// Length of the run of identical colors at the top of the tube.
  int get topRun {
    if (units.isEmpty) return 0;
    final c = units.last;
    var n = 0;
    for (var i = units.length - 1; i >= 0 && units[i] == c; i--) {
      n++;
    }
    return n;
  }

  /// A tube is solved when it is empty or full of a single color.
  bool get isSolved {
    if (units.isEmpty) return true;
    if (units.length != kTubeCapacity) return false;
    final c = units.first;
    for (final u in units) {
      if (u != c) return false;
    }
    return true;
  }

  Tube copyWith({List<int>? units, bool? frozen}) =>
      Tube(units ?? List<int>.of(this.units), frozen: frozen ?? this.frozen);

  @override
  bool operator ==(Object other) =>
      other is Tube &&
      other.frozen == frozen &&
      _listEq(other.units, units);

  @override
  int get hashCode => Object.hash(frozen, Object.hashAll(units));

  @override
  String toString() => '${frozen ? "*" : ""}$units';
}

bool _listEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A pour: move the maximal run of the source's top color into the target.
class Move {
  const Move(this.from, this.to, this.count);

  final int from;
  final int to;

  /// Number of units that actually moved (filled in by [Board.apply]).
  final int count;

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.from == from &&
      other.to == to &&
      other.count == count;

  @override
  int get hashCode => Object.hash(from, to, count);

  @override
  String toString() => 'Move($from->$to x$count)';
}

/// Result of checking or applying a tap-to-pour.
class PourResult {
  const PourResult._(this.board, this.move, this.reason);

  /// The new board when legal, otherwise null.
  final Board? board;

  /// The move that was performed, when legal.
  final Move? move;

  /// Why the pour was illegal (null when legal).
  final IllegalReason? reason;

  bool get isLegal => board != null;

  static PourResult legal(Board b, Move m) => PourResult._(b, m, null);
  static PourResult illegal(IllegalReason r) => PourResult._(null, null, r);
}

enum IllegalReason {
  sameTube,
  outOfRange,
  sourceEmpty,
  sourceFrozen,
  targetFull,
  colorMismatch,
}

/// Immutable board: a list of tubes.
class Board {
  Board(List<Tube> tubes, {this.capacity = kTubeCapacity})
      : tubes = List<Tube>.unmodifiable(tubes);

  final List<Tube> tubes;
  final int capacity;

  int get tubeCount => tubes.length;

  /// Legality of a pour from [from] to [to] (indices into [tubes]).
  IllegalReason? checkPour(int from, int to) {
    if (from == to) return IllegalReason.sameTube;
    if (from < 0 || to < 0 || from >= tubes.length || to >= tubes.length) {
      return IllegalReason.outOfRange;
    }
    final src = tubes[from];
    final dst = tubes[to];
    if (src.isEmpty) return IllegalReason.sourceEmpty;
    if (src.frozen) return IllegalReason.sourceFrozen;
    if (dst.isEmpty) return null;
    if (dst.length >= capacity) return IllegalReason.targetFull;
    if (dst.top != src.top) return IllegalReason.colorMismatch;
    return null;
  }

  /// How many units a legal pour from [from] to [to] would move.
  int pourAmount(int from, int to) {
    final src = tubes[from];
    final dst = tubes[to];
    final room = capacity - dst.length;
    final run = src.topRun;
    return run < room ? run : room;
  }

  /// Applies a tap-to-pour. Returns [PourResult.illegal] for invalid taps.
  PourResult pour(int from, int to) {
    final reason = checkPour(from, to);
    if (reason != null) return PourResult.illegal(reason);
    final count = pourAmount(from, to);
    final src = tubes[from];
    final dst = tubes[to];
    final color = src.top;

    final newSrc = src.units.sublist(0, src.length - count);
    final newDstUnits = List<int>.of(dst.units)..addAll(List.filled(count, color));
    final newTubes = List<Tube>.of(tubes);
    newTubes[from] = Tube(newSrc, frozen: src.frozen);
    // A pour that lands on a frozen tube thaws it.
    newTubes[to] = Tube(newDstUnits, frozen: false);
    return PourResult.legal(
      Board(newTubes, capacity: capacity),
      Move(from, to, count),
    );
  }

  /// All legal pours in this state.
  List<Move> legalMoves() {
    final moves = <Move>[];
    for (var f = 0; f < tubes.length; f++) {
      for (var t = 0; t < tubes.length; t++) {
        if (checkPour(f, t) == null) {
          moves.add(Move(f, t, pourAmount(f, t)));
        }
      }
    }
    return moves;
  }

  bool get hasLegalMove {
    for (var f = 0; f < tubes.length; f++) {
      for (var t = 0; t < tubes.length; t++) {
        if (checkPour(f, t) == null) return true;
      }
    }
    return false;
  }

  /// Win: every tube is empty or full of one color, and each color lives in
  /// exactly one tube.
  bool get isWon {
    final seen = <int>{};
    for (final t in tubes) {
      if (!t.isSolved) return false;
      if (t.isEmpty) continue;
      if (!seen.add(t.top)) return false;
    }
    // Also make sure no color is split: every non-empty tube's color must be
    // unique (checked above) and no color appears in another tube.
    final counts = <int, int>{};
    for (final t in tubes) {
      for (final u in t.units) {
        counts[u] = (counts[u] ?? 0) + 1;
      }
    }
    return counts.isEmpty || counts.values.every((n) => n == capacity);
  }

  /// Sum over colors of (tubes containing that color - 1), plus blocks.
  /// Used as a lower bound by the solver: block count minus color count.
  int get blockCount {
    var blocks = 0;
    for (final t in tubes) {
      for (var i = 0; i < t.length; i++) {
        if (i == 0 || t.units[i] != t.units[i - 1]) blocks++;
      }
    }
    return blocks;
  }

  /// Canonical key. Tube order is ignored, so equivalent boards match.
  String get canonicalKey {
    final parts = tubes
        .map((t) => '${t.frozen ? "f" : "-"}${t.units.join(",")}')
        .toList()
      ..sort();
    return parts.join('|');
  }

  @override
  bool operator ==(Object other) {
    if (other is! Board || other.tubes.length != tubes.length) return false;
    for (var i = 0; i < tubes.length; i++) {
      if (other.tubes[i] != tubes[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(tubes);

  @override
  String toString() => tubes.map((t) => t.toString()).join(' ');
}
