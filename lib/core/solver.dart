/// A* solver with duplicate-state pruning and a time/node budget.
///
/// Heuristic: blocks - colors. Each pour removes at most one color block
/// (a maximal same-color run) from the board, and a solved board has exactly
/// one block per color, so the heuristic never overestimates.
library;

import 'board.dart';

class SolveResult {
  const SolveResult({
    required this.solved,
    required this.optimal,
    required this.path,
  });

  /// True when a winning sequence was found within budget.
  final bool solved;

  /// Minimum number of pours. A* with an admissible heuristic returns the
  /// optimum, so this is proven whenever [solved] is true. Null when unsolved.
  final int? optimal;

  /// The moves of the found solution (empty when unsolved).
  final List<Move> path;
}

class _Node {
  _Node(this.board, this.g, this.h, this.parent, this.move);
  final Board board;
  final int g;
  final int h;
  final _Node? parent;
  final Move? move;
  int get f => g + h;
}

class _Heap {
  final List<_Node> _items = [];

  int get length => _items.length;
  bool get isEmpty => _items.isEmpty;

  void push(_Node n) {
    _items.add(n);
    var i = _items.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (_cmp(_items[p], _items[i]) <= 0) break;
      _swap(p, i);
      i = p;
    }
  }

  _Node pop() {
    final top = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      var i = 0;
      while (true) {
        final l = 2 * i + 1;
        final r = l + 1;
        var m = i;
        if (l < _items.length && _cmp(_items[l], _items[m]) < 0) m = l;
        if (r < _items.length && _cmp(_items[r], _items[m]) < 0) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  static int _cmp(_Node a, _Node b) {
    if (a.f != b.f) return a.f - b.f;
    // Prefer deeper nodes on ties: finds a solution sooner.
    return b.g - a.g;
  }

  void _swap(int a, int b) {
    final t = _items[a];
    _items[a] = _items[b];
    _items[b] = t;
  }
}

/// Solves [start]. Stops after [maxNodes] expansions or [budget] wall time.
/// Pass a [clock] for deterministic tests.
SolveResult solve(
  Board start, {
  int maxNodes = 2000000,
  Duration budget = const Duration(seconds: 5),
  Stopwatch? clock,
}) {
  final sw = clock ?? (Stopwatch()..start());
  final colors = <int>{};
  for (final t in start.tubes) {
    colors.addAll(t.units);
  }
  final goalBlocks = colors.length;

  int heuristic(Board b) {
    final h = b.blockCount - goalBlocks;
    return h < 0 ? 0 : h;
  }

  if (start.isWon) {
    return const SolveResult(
      solved: true,
      optimal: 0,
      path: [],
    );
  }

  final open = _Heap();
  final best = <String, int>{};
  open.push(_Node(start, 0, heuristic(start), null, null));
  best[start.canonicalKey] = 0;
  var expanded = 0;

  while (!open.isEmpty) {
    if (expanded >= maxNodes || sw.elapsed > budget) {
      return const SolveResult(
        solved: false,
        optimal: null,
        path: [],
      );
    }
    final node = open.pop();
    final key = node.board.canonicalKey;
    if (best[key] != null && best[key]! < node.g) continue; // stale entry
    expanded++;

    if (node.board.isWon) {
      return SolveResult(
        solved: true,
        optimal: node.g,
        path: _path(node),
      );
    }

    for (final m in node.board.legalMoves()) {
      final res = node.board.pour(m.from, m.to);
      final next = res.board!;
      final g = node.g + 1;
      final nk = next.canonicalKey;
      final prev = best[nk];
      if (prev != null && prev <= g) continue;
      best[nk] = g;
      open.push(_Node(next, g, heuristic(next), node, res.move));
    }
  }

  // Open list drained: the whole reachable space was explored with no win.
  return const SolveResult(solved: false, optimal: null, path: []);
}

List<Move> _path(_Node end) {
  final moves = <Move>[];
  for (_Node? n = end; n != null && n.move != null; n = n.parent) {
    moves.add(n.move!);
  }
  return moves.reversed.toList();
}

/// Replays [moves] from [start] and returns true when it wins.
bool verifyPath(Board start, List<Move> moves) {
  var b = start;
  for (final m in moves) {
    final r = b.pour(m.from, m.to);
    if (!r.isLegal) return false;
    b = r.board!;
  }
  return b.isWon;
}
