/// JSON encoding for the shipped level asset (assets/levels.json.gz).
library;

import 'board.dart';
import 'generator.dart';

/// Encodes a solved level as a JSON-ready map.
Map<String, Object> encodeLevel(Level level) {
  final frozen = <int>[];
  final tubes = <List<int>>[];
  for (var i = 0; i < level.start.tubeCount; i++) {
    final t = level.start.tubes[i];
    tubes.add(List<int>.of(t.units));
    if (t.frozen) frozen.add(i);
  }
  return {
    'id': level.id,
    'colors': level.colorCount,
    'tubes': tubes,
    'frozen': frozen,
    'optimal': level.optimal,
    // Each pour: [from, to, count].
    'solution': [
      for (final m in level.solution) [m.from, m.to, m.count],
    ],
  };
}

/// Rebuilds the starting board from an encoded level entry.
Board decodeBoard(Map<String, Object?> entry) {
  final tubes = (entry['tubes'] as List).cast<List>();
  final frozen = (entry['frozen'] as List).cast<int>().toSet();
  return Board([
    for (var i = 0; i < tubes.length; i++)
      Tube(tubes[i].cast<int>(), frozen: frozen.contains(i)),
  ]);
}

/// Decodes the stored solution as moves.
List<Move> decodeSolution(Map<String, Object?> entry) {
  return [
    for (final s in (entry['solution'] as List).cast<List>())
      Move(s[0] as int, s[1] as int, s[2] as int),
  ];
}
