import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/level_repository.dart';
import 'package:potion_lab/main.dart';
import 'package:potion_lab/screens/gameplay_screen.dart';

import '../helpers/fake_audio.dart';

void main() {
  testWidgets('home opens level 1 with the action bar', (tester) async {
    installFakeServices();
    await tester.pumpWidget(const PotionLabApp());
    // Splash runs for 2 seconds, then fades into Home.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Play Level 1'), findsOneWidget);

    await tester.tap(find.text('Play Level 1'));
    // Flame keeps a ticker alive, so pump fixed frames instead of settling.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(GameplayScreen), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Hint'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);
    expect(find.text('Add tube'), findsOneWidget);
  });

  test('the shipped level asset decodes into playable levels', () {
    // Tests run from the project root, so the asset path is relative to it.
    final bytes = File('assets/levels.json.gz').readAsBytesSync();
    final repo = LevelRepository.fromGzip(bytes);
    expect(repo.count, greaterThanOrEqualTo(1));
    final level = repo.levelAt(1);
    expect(level.start.isWon, isFalse);
    expect(level.optimal, greaterThan(0));
  });
}
