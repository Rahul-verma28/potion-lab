import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/level_repository.dart';
import 'package:potion_lab/core/solver.dart';

/// Acceptance check from the spec: every shipped level is solver-verified.
/// Replays each stored solution from the stored start and confirms it wins.
void main() {
  late LevelRepository repo;

  setUpAll(() {
    repo = LevelRepository.fromGzip(
        File('assets/levels.json.gz').readAsBytesSync());
  });

  test('the asset holds levels 1 to 1000', () {
    expect(repo.count, 1000);
  });

  test('every level is solvable and its stored optimum matches the solution',
      () {
    final unsolved = <int>[];
    final mismatched = <int>[];
    for (var id = 1; id <= repo.count; id++) {
      final level = repo.levelAt(id);
      if (!verifyPath(level.start, level.solution)) unsolved.add(id);
      if (level.solution.length != level.optimal) mismatched.add(id);
    }
    expect(unsolved, isEmpty, reason: 'levels that do not win');
    expect(mismatched, isEmpty, reason: 'optimum differs from solution');
  });
}
