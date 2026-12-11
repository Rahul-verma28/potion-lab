import 'dart:convert';
import 'dart:math' as math;

/// Saved player progress: coins, best stars per level, unlocks and the daily
/// challenge record. Pure logic so it can be tested without storage.
///
/// Coin rules (spec section 10): a level pays 10 base plus 5 per star. Every
/// 10th level pays a 50-coin milestone. The daily chest pays 5 to 25 coins once
/// per day. Streak bonuses at 7 and 30 days are assumptions (see CHANGELOG).
class Progress {
  Progress({
    this.coins = 0,
    Map<int, int>? stars,
    this.highestCompleted = 0,
    Set<String>? dailyDone,
    this.lastChestDay,
    this.onboardingDone = false,
    this.lastDailyStreakBonusDay,
    Set<String>? themes,
  })  : stars = stars ?? <int, int>{},
        dailyDone = dailyDone ?? <String>{},
        themes = themes ?? <String>{'potion_lab'};

  /// Themes the player owns. Potion Lab is always owned.
  final Set<String> themes;

  int coins;

  /// Best stars per level id.
  final Map<int, int> stars;

  /// Highest level id completed so far (0 for a new player).
  int highestCompleted;

  /// Day keys (yyyy-mm-dd) on which the daily challenge was completed.
  final Set<String> dailyDone;

  /// Day key of the last claimed daily chest.
  String? lastChestDay;

  /// Last day a streak bonus was paid, so each bonus is paid once.
  String? lastDailyStreakBonusDay;

  bool onboardingDone;

  /// The level the Play button starts.
  int get currentLevel => highestCompleted + 1;

  /// Levels are unlocked in order: a level is open when it is at most one past
  /// the highest completed level.
  bool isUnlocked(int id) => id >= 1 && id <= highestCompleted + 1;

  int bestStars(int id) => stars[id] ?? 0;

  /// Records a win. Returns the coins earned (level reward plus milestone).
  int completeLevel(int id, int earnedStars) {
    var reward = 10 + 5 * earnedStars;
    if (id % 10 == 0) reward += 50;
    coins += reward;
    final best = stars[id] ?? 0;
    if (earnedStars > best) stars[id] = earnedStars;
    if (id > highestCompleted) highestCompleted = id;
    return reward;
  }

  /// Marks a day's daily puzzle done. Returns the streak bonus paid (0 if none).
  int completeDaily(String dayKey, DateTime day) {
    if (!dailyDone.add(dayKey)) return 0;
    final streak = streakEndingOn(day);
    var bonus = 0;
    if ((streak == 7 || streak == 30) &&
        lastDailyStreakBonusDay != dayKey) {
      bonus = streak == 7 ? 50 : 200;
      lastDailyStreakBonusDay = dayKey;
      coins += bonus;
    }
    return bonus;
  }

  /// Consecutive completed days ending at [day] (or yesterday, so a streak
  /// is not lost before the player has played today).
  int streakEndingOn(DateTime day) {
    var count = 0;
    var cursor = DateTime(day.year, day.month, day.day);
    if (!dailyDone.contains(dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (dailyDone.contains(dayKey(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// Claims the free daily chest once per day: 5 to 25 coins at random.
  /// Returns the coins paid, or 0 if already claimed today.
  int claimChest(String dayKey, math.Random rng) {
    if (lastChestDay == dayKey) return 0;
    lastChestDay = dayKey;
    final coinsPaid = 5 + rng.nextInt(21);
    coins += coinsPaid;
    return coinsPaid;
  }

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Map<String, Object?> toJson() => {
        'coins': coins,
        'stars': {for (final e in stars.entries) '${e.key}': e.value},
        'highestCompleted': highestCompleted,
        'dailyDone': dailyDone.toList()..sort(),
        'lastChestDay': lastChestDay,
        'lastDailyStreakBonusDay': lastDailyStreakBonusDay,
        'onboardingDone': onboardingDone,
        'themes': themes.toList()..sort(),
      };

  factory Progress.fromJson(Map<String, Object?> j) {
    final starMap = <int, int>{};
    final raw = (j['stars'] as Map?) ?? const {};
    raw.forEach((k, v) => starMap[int.parse(k as String)] = v as int);
    return Progress(
      coins: (j['coins'] as int?) ?? 0,
      stars: starMap,
      highestCompleted: (j['highestCompleted'] as int?) ?? 0,
      dailyDone: ((j['dailyDone'] as List?) ?? const []).cast<String>().toSet(),
      lastChestDay: j['lastChestDay'] as String?,
      lastDailyStreakBonusDay: j['lastDailyStreakBonusDay'] as String?,
      onboardingDone: (j['onboardingDone'] as bool?) ?? false,
      themes: {'potion_lab', ...((j['themes'] as List?) ?? const []).cast<String>()},
    );
  }

  String encode() => jsonEncode(toJson());

  static Progress decode(String s) =>
      Progress.fromJson(jsonDecode(s) as Map<String, Object?>);
}

/// Storage for [Progress]. The app uses Hive; tests use [MemoryProgressStore].
abstract class ProgressStore {
  Future<Progress> load();
  Future<void> save(Progress progress);
}

class MemoryProgressStore implements ProgressStore {
  String? _raw;

  @override
  Future<Progress> load() async =>
      _raw == null ? Progress() : Progress.decode(_raw!);

  @override
  Future<void> save(Progress progress) async {
    _raw = progress.encode();
  }
}
