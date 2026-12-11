# Changelog

## Unreleased

### Build step 1: core rules, solver, unit tests
- `lib/core/board.dart`: tubes (capacity 4), tap-to-pour with maximal pours,
  illegal-reason reporting, frozen units (source-blocked, thawed by a landing
  pour), win check, legal-move and stuck detection.
- `lib/core/solver.dart`: A* with duplicate-state pruning, node and time
  budget. Heuristic: color blocks minus colors (admissible).
- Tests: `test/core/board_test.dart`, `test/core/solver_test.dart` (A* matches
  BFS on 25 random boards).

### Build step 2: level generator and 1 to 1000 asset
- `lib/core/generator.dart`: deterministic per level number; tiers from spec
  section 4; frozen units from level 25.
- `tools/build_levels.dart`: full build and `--merge` mode.
- `assets/levels.json.gz`: 1000 levels, each solver-verified. Stored fields:
  start tubes, frozen tube indices, optimal move count, one solution.
- Tests: `test/core/generator_test.dart`, `test/core/asset_levels_test.dart`.

### Build step 3: gameplay board and level session
- `lib/core/level_session.dart`: selection, invalid-tap handling, undo (3 free),
  hint (1 free, uses the stored solution, falls back to the solver), restart,
  add tube (1 free), stars (3/2/1 from optimal + 2 and + 6).
- `lib/game/potion_game.dart`: Flame board. Tap hit-testing, selected-tube lift
  (12 px), invalid-move shake (4 px, 3 cycles, 300 ms) and red flash (150 ms).
- `lib/screens/gameplay_screen.dart`: HUD, action bar, win and no-moves dialogs.
- `lib/main.dart`: placeholder home with "Play Level 1".
- Tests: `test/core/level_session_test.dart`, `test/widget/app_smoke_test.dart`.

### Build step 4: animation and polish
- Selection lift and float, pour tilt and drain, landing splash, win bounce and
  confetti, star pop, bubbles (up to 6 per tube), input lock during a pour.
- `Motion.reduce` halves durations and removes floating and confetti.
- Tests: `test/game/motion_test.dart`, `test/game/board_render_test.dart`.

### Build step 5: audio
- 15 sound effects and 3 music tracks, placeholder synthesized sounds encoded to
  AAC `.m4a` (`tools/build_audio.dart`, requires ffmpeg).
- `lib/services/audio_service.dart`: pitch jitter (±3%), pour pitch by color,
  music ducking during dialogs, pause on background.
- `lib/services/settings.dart`: sound, music and haptics toggles; defaults
  music 40%, effects 80%.
- Tests: `test/services/audio_service_test.dart`, `test/services/settings_test.dart`.

### Build step 6: screens
- Splash (2 s bubbling logo, then fade), Home (Play button with glow, Daily and
  Map cards, Shop and Settings), Level Map (chapter banners, stars, locks, preview
  card), Daily Challenge (month calendar, streak, chest, play today), Shop (Coins,
  Remove Ads, Starter Pack, Themes, Restore Purchases), Settings.
- Gameplay: Level Complete with star pop and coins, double coins (rewarded), No
  Moves dialog, first-session guide for levels 1 to 3.

### Build step 7: saved progress
- `lib/services/progress.dart` and `hive_progress_store.dart`: coins, stars, daily
  days, chest and streak bonus days, onboarding flag, owned themes. Saved after
  each change.
- `lib/core/daily.dart`: on-device daily puzzle, solver-checked, 2 s budget, falls
  back to the shipped level pool.
- Tests: `test/services/progress_test.dart`, `test/core/daily_test.dart`.

### Build step 8: ads, purchases (test IDs and policy)
- `lib/config/ad_config.dart`: Google test IDs only, frequency caps, first
  interstitial from level 5.
- `lib/services/ad_policy.dart`: 90 s gap, every 3rd level from 6, max 10 a day.
- `lib/services/ad_service.dart`: rewarded and interstitial loading with an offline
  state; rewards granted only on the full-video callback.
- `lib/services/purchases.dart`: store prices shown as returned, restore re-applies
  ownership without repeating coins.
- Not done: UMP consent form and privacy options screen, App Tracking Transparency
  prompt, analytics.
- Tests: `test/services/ad_policy_test.dart`.

### Build step 9: localization
- `lib/l10n/strings.dart`: English and Arabic strings, Eastern Arabic digits
  option, RTL direction under the Arabic locale.
- `assets/fonts/Cairo.ttf` bundled for Arabic text.
- Tests: `test/l10n/strings_test.dart`.

### Not yet built
- Build step 10 items not yet done: the color-blind pattern overlay on units
  (palette helper exists, not drawn), the 130% font-scale check, a full
  accessibility labelling pass, and the frame-time measurement.
- Build step 11: store assets (1024 px icon, EN and AR screenshots, short
  description).
- Consent (UMP), App Tracking Transparency prompt, analytics, and onboarding
  pointers beyond the first-session guide.
