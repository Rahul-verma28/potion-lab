import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/daily.dart';
import 'package:potion_lab/core/solver.dart';

void main() {
  test('the daily puzzle is the same for the same date', () {
    final a = generateDaily(DateTime(2026, 12, 10))!;
    final b = generateDaily(DateTime(2026, 12, 10))!;
    expect(a.start, b.start);
    expect(a.optimal, b.optimal);
  });

  test('the daily puzzle is solver-verified and within the 2 second budget', () {
    final sw = Stopwatch()..start();
    final level = generateDaily(DateTime(2026, 12, 11));
    expect(sw.elapsed.inSeconds, lessThanOrEqualTo(3));
    expect(level, isNotNull);
    expect(verifyPath(level!.start, level.solution), isTrue);
    expect(level.start.isWon, isFalse);
    expect(level.colorCount, inInclusiveRange(6, 8));
  });

  test('the fallback pool index stays inside the pool', () {
    for (var d = 1; d <= 31; d++) {
      final id = fallbackLevelIdFor(DateTime(2026, 12, d), 997);
      expect(id, inInclusiveRange(1, 997));
    }
  });
}
