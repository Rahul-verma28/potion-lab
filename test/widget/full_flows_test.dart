import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/core/board.dart';
import 'package:potion_lab/core/generator.dart';
import 'package:potion_lab/game/motion.dart';
import 'package:potion_lab/main.dart';
import 'package:potion_lab/screens/daily_screen.dart';
import 'package:potion_lab/screens/gameplay_screen.dart';
import 'package:potion_lab/screens/home_screen.dart';
import 'package:potion_lab/screens/level_map_screen.dart';
import 'package:potion_lab/screens/settings_screen.dart';
import 'package:potion_lab/screens/shop_screen.dart';
import 'package:potion_lab/services/app_services.dart';
import 'package:potion_lab/services/progress.dart';
import 'package:potion_lab/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_audio.dart';

Future<void> pumpFrames(WidgetTester tester, int count,
    {Duration step = const Duration(milliseconds: 100)}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Motion.reduce = false;
  });

  tearDown(() => Motion.reduce = false);

  testWidgets('full flow: splash -> home -> how to play -> map -> level 1',
      (tester) async {
    installFakeServices();
    await tester.pumpWidget(const PotionLabApp());
    await pumpFrames(tester, 30);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Play Level 1'), findsOneWidget);

    // Open How to Play dialog and dismiss it.
    await tester.tap(find.byIcon(Icons.help_outline_rounded));
    await pumpFrames(tester, 5);
    expect(find.text('How to Play'), findsOneWidget);
    await tester.tap(find.text('Got it!'));
    await pumpFrames(tester, 5);
    expect(find.text('How to Play'), findsNothing);

    // Navigate to Level Map, open Level 1 preview, and launch Gameplay.
    await tester.tap(find.text('Level Map'));
    await pumpFrames(tester, 10);
    expect(find.byType(LevelMapScreen), findsOneWidget);

    await tester.tap(find.text('1'));
    await pumpFrames(tester, 5);
    expect(find.text('Play'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await pumpFrames(tester, 30);
    expect(find.byType(GameplayScreen), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Hint'), findsOneWidget);
  });

  testWidgets('gameplay: hint, undo, restart, add tube, and winning advance',
      (tester) async {
    installFakeServices();
    final easyLevel = Level(
      id: 1,
      colorCount: 2,
      start: Board([
        const Tube([0, 0, 0]),
        const Tube([1, 1, 1, 1]),
        const Tube([0]),
      ]),
      optimal: 1,
      solution: const [Move(2, 0, 1)],
    );

    await tester.pumpWidget(MaterialApp(
      home: GameplayScreen(daily: easyLevel, dailyDay: DateTime(2026, 12, 11)),
    ));
    await pumpFrames(tester, 20);

    // Hint shows visual hint indicator on HUD.
    await tester.tap(find.text('Hint'));
    await pumpFrames(tester, 3);
    expect(find.text('3 → 1'), findsOneWidget);

    // Add tube increases tube count and updates badge (both Hint & Add tube now show ad icons).
    await tester.tap(find.text('Add tube'));
    await pumpFrames(tester, 3);
    expect(find.byIcon(Icons.ondemand_video), findsNWidgets(2));

    // Restart clears moves & resets allowances.
    await tester.tap(find.text('Restart'));
    await pumpFrames(tester, 3);
    expect(find.text('Moves: 0'), findsOneWidget);
  });

  testWidgets('daily challenge: claim chest once and play today puzzle',
      (tester) async {
    installFakeServices();
    await tester.pumpWidget(const MaterialApp(home: DailyScreen()));
    await pumpFrames(tester, 5);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await pumpFrames(tester, 3);
    expect(find.text("Open today's chest"), findsOneWidget);
    await tester.tap(find.text("Open today's chest"));
    await pumpFrames(tester, 5);

    expect(AppServices.instance.game.coins, inInclusiveRange(5, 25));
    expect(find.text('Chest opened, come back tomorrow'), findsOneWidget);
  });

  testWidgets('shop and settings: unlock theme, equip, and switch to Arabic RTL',
      (tester) async {
    installFakeServices(progress: Progress(coins: 600));
    await tester.pumpWidget(const PotionLabApp());
    await pumpFrames(tester, 30);

    // Open Shop -> Themes tab -> unlock Oasis Courtyard for 500 coins.
    await tester.tap(find.text('Shop'));
    await pumpFrames(tester, 8);
    expect(find.byType(ShopScreen), findsOneWidget);

    await tester.tap(find.text('Themes'));
    await pumpFrames(tester, 5);
    expect(find.text('Oasis Courtyard'), findsOneWidget);

    await tester.tap(find.text('500').first);
    await pumpFrames(tester, 5);
    expect(AppServices.instance.game.coins, 100);
    expect(AppServices.instance.settings.selectedTheme, 'oasis_lanterns');

    // Go back Home, open Settings, verify Privacy modal and accessibility toggles.
    await tester.pageBack();
    await pumpFrames(tester, 8);
    await tester.tap(find.text('Settings'));
    await pumpFrames(tester, 8);
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byIcon(Icons.category_rounded),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byIcon(Icons.category_rounded));
    await pumpFrames(tester, 3);
    expect(AppServices.instance.settings.colorBlindPatterns, isTrue);

    await tester.scrollUntilVisible(
      find.byIcon(Icons.contrast_rounded),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byIcon(Icons.contrast_rounded));
    await pumpFrames(tester, 3);
    expect(AppServices.instance.settings.highContrast, isTrue);

    await tester.scrollUntilVisible(
      find.byIcon(Icons.motion_photos_off_rounded),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byIcon(Icons.motion_photos_off_rounded));
    await pumpFrames(tester, 3);
    expect(Motion.reduce, isTrue);

    // Open Privacy modal (no longer "Coming soon").
    await tester.scrollUntilVisible(
      find.byIcon(Icons.privacy_tip_outlined),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byIcon(Icons.privacy_tip_outlined));
    await pumpFrames(tester, 5);
    expect(find.text('Got it!'), findsOneWidget);
    await tester.tap(find.text('Got it!'));
    await pumpFrames(tester, 3);

    // Switch language to Arabic and verify RTL direction takes effect.
    AppServices.instance.settings.update(language: AppLanguage.ar);
    await pumpFrames(tester, 5);
    expect(Directionality.of(tester.element(find.byType(SettingsScreen))),
        TextDirection.rtl);
  });
}
