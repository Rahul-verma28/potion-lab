# Potion Lab

Water/color sort puzzle, Flutter + Flame. Status: **build steps 1 to 9 of 11 done**, with the open items listed in CHANGELOG.md. Steps 10 and 11 and the consent flow are still to do.

## Requirements

- Flutter 3.50 or newer (stable). Tested with 3.50.2 on Windows.
- Android: Android SDK with API 26+ (Android Studio or command-line tools).
- iOS: macOS with Xcode and CocoaPods (not set up in this checkout; needs a Mac).

## Run

```powershell
flutter pub get
flutter run
```

## Test

```powershell
flutter analyze
flutter test
```

`test/core` covers the rules (every legal and illegal pour), the solver (checked
against BFS on small boards), the generator, and an acceptance check that replays
every stored solution in `assets/levels.json.gz`.

## Levels

Levels are generated offline and shipped as a compressed asset, so the app never
solves at runtime.

```powershell
# Full build, levels 1..1000 (slowest on the frozen tiers)
dart run tools/build_levels.dart

# Re-generate specific ids and merge them into the existing asset
dart run tools/build_levels.dart --merge 302,671,849
```

Each level is verified by the solver. The stored solution is replayed and must
win, and the stored optimal count is the solver's A* result.

## Layout

```
lib/core/      rules (board.dart), solver, generator, level session, level codec
lib/game/      Flame board component (tubes, lift, shake, taps)
lib/screens/   gameplay screen (HUD, win and no-moves dialogs)
lib/theme/     unit palette
tools/         build_levels.dart (level generator script)
assets/        levels.json.gz
test/          core rules, solver, generator, asset acceptance, widget smoke test
```

## Ads and store setup

Ad unit IDs (Google test IDs only) and frequency caps are in
`lib/config/ad_config.dart`. Store product IDs are in `lib/services/purchases.dart`.
Real ad units and store products must be created in AdMob and the store consoles
before release; the app does not yet ask for UMP consent.
