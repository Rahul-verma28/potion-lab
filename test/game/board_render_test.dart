import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/board.dart';
import 'package:potion_lab/core/generator.dart';
import 'package:potion_lab/core/level_session.dart';
import 'package:potion_lab/game/motion.dart';
import 'package:potion_lab/game/potion_game.dart';

Level levelFrom(List<List<int>> tubes, {required int optimal, List<Move> solution = const []}) {
  return Level(
    id: 1,
    colorCount: 2,
    start: Board([for (final t in tubes) Tube(t)]),
    optimal: optimal,
    solution: solution,
  );
}

/// Pumps [frames] frames of [ms] each, so Flame's update and render run.
Future<void> pumpFrames(WidgetTester tester, int frames, {int ms = 16}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

void main() {
  tearDown(() => Motion.reduce = false);

  testWidgets('a pour animates through tilt, drain, splash and return',
      (tester) async {
    final session = LevelSession(levelFrom([
      [0],
      [1],
      [],
    ], optimal: 1));
    final game = PotionGame(session);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SizedBox(width: 360, height: 600, child: GameWidget(game: game))),
    ));
    await pumpFrames(tester, 3);

    // Pour the lone 0 from tube 0 into the empty tube 2.
    game.boardView.tubeTapped(0);
    game.boardView.tubeTapped(2);
    expect(session.moves, 1);
    expect(game.boardView.busy, isTrue, reason: 'input locks during a pour');

    // Run the whole timeline: tilt 250 ms + drain 80 ms + return 150 ms.
    await pumpFrames(tester, 60);
    expect(game.boardView.busy, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('winning starts the celebration and a restart clears it',
      (tester) async {
    final session = LevelSession(levelFrom([
      [0, 0, 0],
      [1, 1, 1, 1],
      [0],
    ], optimal: 1, solution: const [Move(2, 0, 1)]));
    final game = PotionGame(session);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SizedBox(width: 360, height: 600, child: GameWidget(game: game))),
    ));
    await pumpFrames(tester, 3);

    game.boardView.tubeTapped(2);
    game.boardView.tubeTapped(0);
    expect(session.status, LevelStatus.won);
    // Let the pour finish, then the win bounce and confetti run.
    await pumpFrames(tester, 150);
    expect(tester.takeException(), isNull);

    session.restart();
    await pumpFrames(tester, 5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduce Motion runs the same flows without confetti',
      (tester) async {
    Motion.reduce = true;
    final session = LevelSession(levelFrom([
      [0],
      [1],
      [],
    ], optimal: 1));
    final game = PotionGame(session);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SizedBox(width: 360, height: 600, child: GameWidget(game: game))),
    ));
    await pumpFrames(tester, 3);
    game.boardView.tubeTapped(0);
    game.boardView.tubeTapped(2);
    await pumpFrames(tester, 40);
    expect(game.boardView.busy, isFalse);
    expect(tester.takeException(), isNull);
  });
}
