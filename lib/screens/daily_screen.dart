import 'package:flutter/material.dart';

import '../core/daily.dart';
import '../core/generator.dart';
import '../core/level_repository.dart';
import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../theme/game_theme.dart';
import '../widgets/chunky_button.dart';
import '../widgets/game_panel.dart';
import '../widgets/potion_backdrop.dart';
import '../widgets/potion_flask_art.dart';
import 'gameplay_screen.dart';

/// Daily Challenge: carved streak banner, calendar panel, custom-illustrated
/// treasure chest card, and "Play today's puzzle".
class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  bool _loading = false;

  Future<void> _playToday() async {
    setState(() => _loading = true);
    final today = DateTime.now();
    Level? level = generateDaily(today);
    if (level == null) {
      final repo = await LevelRepository.shared();
      level = repo.levelAt(fallbackLevelIdFor(today, repo.count));
    }
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GameplayScreen(daily: level, dailyDay: today),
    ));
  }

  Future<void> _claimChest() async {
    final app = AppServices.instance;
    final s = Strings.of(context, eastern: app.settings.easternDigits);
    final paid = await app.game.claimChest(DateTime.now());
    if (!mounted) return;
    final text = paid > 0
        ? s.t('chestCoins', args: {'n': paid})
        : s.t('chestClaimed');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppServices.instance;
    final s = Strings.of(context, eastern: app.settings.easternDigits);
    final t = GameThemeData.byId(app.settings.selectedTheme);
    final now = DateTime.now();
    final game = app.game;
    final first = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leading = first.weekday % 7;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          s.t('dailyChallenge'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: PotionBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: game,
            builder: (context, _) {
              final chestClaimed = game.chestClaimedOn(now);
              return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: GamePanel(
                    theme: t,
                    radius: 30,
                    depth: 3,
                    borderColor: t.gold.withValues(alpha: 0.7),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            color: t.gold, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          s.t('streak', args: {'n': game.streakOn(now)}),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GamePanel(
                  theme: t,
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 7,
                    children: [
                      for (var i = 0; i < leading; i++)
                        const SizedBox.shrink(),
                      for (var day = 1; day <= daysInMonth; day++)
                        _DayCell(
                          label: s.number(day),
                          done: game
                              .dailyDoneOn(DateTime(now.year, now.month, day)),
                          today: day == now.day,
                          theme: t,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GamePanel(
                  theme: t,
                  elevated: true,
                  radius: 22,
                  borderColor:
                      chestClaimed ? t.panelBorder : t.gold.withValues(alpha: 0.8),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const TreasureChestArt(size: 62),
                      const SizedBox(height: 12),
                      ChunkyButton(
                        label: chestClaimed
                            ? s.t('chestClaimed')
                            : s.t('chestOpen'),
                        color: t.gold,
                        onPressed: chestClaimed ? null : _claimChest,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ChunkyButton(
                  label: s.t('playToday'),
                  icon: Icons.play_arrow_rounded,
                  color: t.accent,
                  onPressed: _loading ? null : _playToday,
                ),
              ],
            );
            },
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.done,
    required this.today,
    required this.theme,
  });

  final String label;
  final bool done;
  final bool today;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: today
            ? theme.accent.withValues(alpha: 0.35)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: today ? theme.gold : Colors.transparent,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: done
          ? Icon(Icons.check_circle_rounded,
              color: theme.accentSecondary, size: 22)
          : Text(
              label,
              style: TextStyle(
                color: today ? Colors.white : theme.textMuted,
                fontWeight: today ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
    );
  }
}
