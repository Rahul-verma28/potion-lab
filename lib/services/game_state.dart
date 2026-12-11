import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'progress.dart';

/// Shared, observable player state. Screens listen to it, and every change is
/// saved right away (spec section 12: progress saved after each completed level).
class GameState extends ChangeNotifier {
  GameState(this._store, this._progress, {math.Random? rng})
      : _rng = rng ?? math.Random();

  final ProgressStore _store;
  final math.Random _rng;
  Progress _progress;

  Progress get progress => _progress;
  int get coins => _progress.coins;
  int get currentLevel => _progress.currentLevel;
  int get highestCompleted => _progress.highestCompleted;

  /// Cost of Add Tube or Undo when paid with coins (assumed 50, the spec's
  /// No Moves price). Adjust in one place if the design changes.
  static const int addTubeCost = 50;

  Future<void> _save() async {
    await _store.save(_progress);
    notifyListeners();
  }

  /// Records a win and returns the coins earned.
  Future<int> recordWin(int levelId, int stars) async {
    final earned = _progress.completeLevel(levelId, stars);
    await _save();
    return earned;
  }

  /// Spends coins if there are enough. Returns false otherwise.
  Future<bool> spendCoins(int amount) async {
    if (_progress.coins < amount) return false;
    _progress.coins -= amount;
    await _save();
    return true;
  }

  Future<void> addCoins(int amount) async {
    _progress.coins += amount;
    await _save();
  }

  /// Claims today's free chest. Returns the coins paid, or 0 if claimed.
  Future<int> claimChest(DateTime now) async {
    final paid = _progress.claimChest(Progress.dayKey(now), _rng);
    if (paid > 0) await _save();
    return paid;
  }

  bool chestClaimedOn(DateTime now) =>
      _progress.lastChestDay == Progress.dayKey(now);

  /// Marks the daily puzzle done for [day]. Returns the streak bonus paid.
  Future<int> completeDaily(DateTime day) async {
    final bonus = _progress.completeDaily(Progress.dayKey(day), day);
    await _save();
    return bonus;
  }

  bool dailyDoneOn(DateTime day) =>
      _progress.dailyDone.contains(Progress.dayKey(day));

  int streakOn(DateTime day) => _progress.streakEndingOn(day);

  /// Theme unlock price in coins (spec section 2: Oasis and Crystal cost 500).
  static const int themeCost = 500;

  bool ownsTheme(String theme) => _progress.themes.contains(theme);

  /// Buys a theme with coins. Returns false if the player cannot afford it.
  Future<bool> unlockThemeWithCoins(String theme) async {
    if (ownsTheme(theme)) return true;
    if (_progress.coins < themeCost) return false;
    _progress.coins -= themeCost;
    _progress.themes.add(theme);
    await _save();
    return true;
  }

  /// Applies what a store purchase grants: coins and any theme.
  Future<void> applyGrant({int coins = 0, String? theme}) async {
    _progress.coins += coins;
    if (theme != null) _progress.themes.add(theme);
    await _save();
  }

  /// Grants a theme from a purchase (for example the Starter Pack).
  Future<void> grantTheme(String theme) async {
    _progress.themes.add(theme);
    await _save();
  }

  Future<void> markOnboardingDone() async {
    _progress.onboardingDone = true;
    await _save();
  }

  bool get onboardingDone => _progress.onboardingDone;

  /// Reset for debugging and the "Restart progress" action (not in the spec
  /// screens, so it stays out of the UI for now).
  Future<void> resetAll() async {
    _progress = Progress();
    await _save();
  }
}
