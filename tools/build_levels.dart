// Generates levels and writes assets/levels.json.gz.
//
// Full build (levels 1..1000):
//   dart run tools/build_levels.dart [fromId] [toId]
//
// Retry only some ids and merge them into the existing asset:
//   dart run tools/build_levels.dart --merge 302,671,849
//
// Each level is solver-verified: the stored solution is replayed and must win,
// and the stored optimal count is the solver's A* result.
import 'dart:convert';
import 'dart:io';

import 'package:potion_lab/core/generator.dart';
import 'package:potion_lab/core/level_codec.dart';
import 'package:potion_lab/core/solver.dart';

const String outPath = 'assets/levels.json.gz';

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && args.first == '--merge') {
    await _merge(args.sublist(1).join(',').split(',').map(int.parse).toList());
    return;
  }

  final from = args.isNotEmpty ? int.parse(args[0]) : 1;
  final to = args.length > 1 ? int.parse(args[1]) : 1000;

  final levels = <Map<String, Object>>[];
  final failed = <int>[];
  final sw = Stopwatch()..start();

  for (var id = from; id <= to; id++) {
    final entry = _generate(id);
    if (entry == null) {
      failed.add(id);
      stdout.writeln('level $id: FAILED');
      continue;
    }
    levels.add(entry);
    if (id % 50 == 0) {
      stdout.writeln('level $id done (${sw.elapsed.inSeconds}s)');
    }
  }

  await _write(levels);
  stdout.writeln(
    'wrote ${levels.length} levels to $outPath '
    '(failures: ${failed.length}, ${sw.elapsed.inSeconds}s)',
  );
  if (failed.isNotEmpty) {
    stdout.writeln('failed ids: $failed');
    exitCode = 1;
  }
}

/// Regenerates [ids] with a larger attempt budget and replaces them in the
/// existing asset, keeping every other entry as it is.
Future<void> _merge(List<int> ids) async {
  final doc = jsonDecode(
          utf8.decode(gzip.decode(await File(outPath).readAsBytes())))
      as Map<String, Object?>;
  final byId = <int, Map<String, Object>>{
    for (final e in (doc['levels'] as List).cast<Map<String, Object?>>())
      e['id'] as int: e.cast<String, Object>(),
  };
  final failed = <int>[];
  for (final id in ids) {
    final entry = _generate(id, maxAttempts: 600);
    if (entry == null) {
      failed.add(id);
      stdout.writeln('level $id: still FAILED');
    } else {
      byId[id] = entry;
      stdout.writeln('level $id: regenerated (optimal ${entry['optimal']})');
    }
  }
  final all = byId.keys.toList()..sort();
  await _write([for (final id in all) byId[id]!]);
  stdout.writeln('asset now holds ${all.length} levels; failed: $failed');
  if (failed.isNotEmpty) exitCode = 1;
}

Map<String, Object>? _generate(int id, {int maxAttempts = 200}) {
  final level = generateLevel(
    id,
    maxAttempts: maxAttempts,
    solveBudget: const Duration(seconds: 6),
  );
  if (level == null || !verifyPath(level.start, level.solution)) return null;
  return encodeLevel(level);
}

Future<void> _write(List<Map<String, Object>> levels) async {
  final doc = {
    'format': 1,
    'count': levels.length,
    'levels': levels,
  };
  final bytes = gzip.encode(utf8.encode(jsonEncode(doc)));
  await File(outPath).writeAsBytes(bytes);
}
