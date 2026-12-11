/// Loads the shipped level asset (assets/levels.json.gz).
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'generator.dart';
import 'level_codec.dart';

class LevelRepository {
  LevelRepository(this._entries);

  /// Parses the gzip-compressed JSON produced by tools/build_levels.dart.
  factory LevelRepository.fromGzip(List<int> gzBytes) {
    final doc = jsonDecode(utf8.decode(gzip.decode(gzBytes)))
        as Map<String, Object?>;
    final list = (doc['levels'] as List).cast<Map<String, Object?>>();
    return LevelRepository(list);
  }

  static Future<LevelRepository>? _shared;

  /// Loads the bundled asset once and reuses it everywhere.
  static Future<LevelRepository> shared() {
    return _shared ??= () async {
      final data = await rootBundle.load('assets/levels.json.gz');
      return LevelRepository.fromGzip(data.buffer.asUint8List());
    }();
  }

  final List<Map<String, Object?>> _entries;

  /// Number of levels shipped. Ids are 1..count.
  int get count => _entries.length;

  /// Level [id] (1-based). Throws RangeError when out of range.
  Level levelAt(int id) {
    final e = _entries[id - 1];
    return Level(
      id: e['id'] as int,
      colorCount: e['colors'] as int,
      start: decodeBoard(e),
      optimal: e['optimal'] as int,
      solution: decodeSolution(e),
    );
  }
}
