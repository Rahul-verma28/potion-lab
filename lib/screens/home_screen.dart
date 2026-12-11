import 'package:flutter/material.dart';

import '../core/level_repository.dart';
import '../game/motion.dart';
import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../services/audio_service.dart';
import '../theme/game_theme.dart';
import '../widgets/chunky_button.dart';
import '../widgets/game_panel.dart';
import '../widgets/potion_backdrop.dart';
import '../widgets/potion_flask_art.dart';
import 'daily_screen.dart';
import 'gameplay_screen.dart';
import 'level_map_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

/// Home lobby: carved plaques, interactive apothecary flask, wooden title crest,
/// glowing Play button, illustrated Daily & Map tiles, and bottom dock.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (!Motion.reduce) _glow.repeat(reverse: true);
    AppServices.instance.audio.playMusic(Music.menu);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  void _open(Widget screen) {
    AppServices.instance.audio.playSfx(Sfx.buttonTap);
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _play() async {
    final game = AppServices.instance.game;
    final level = game.currentLevel;
    final repo = await LevelRepository.shared();
    if (!mounted) return;
    if (level > repo.count) {
      _open(const LevelMapScreen());
      return;
    }
    _open(GameplayScreen(levelId: level));
  }

  void _showHowToPlay(Strings s, GameThemeData theme) {
    AppServices.instance.audio.playSfx(Sfx.modalOpen);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GamePanel(
          theme: theme,
          elevated: true,
          radius: 26,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.menu_book_rounded, color: theme.gold),
                  const SizedBox(width: 8),
                  Text(
                    s.t('howToPlay'),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _GuideRow(
                icon: Icons.touch_app_rounded,
                color: theme.accentSecondary,
                text: s.t('howToPlayStep1'),
              ),
              const SizedBox(height: 12),
              _GuideRow(
                icon: Icons.water_drop_rounded,
                color: theme.accent,
                text: s.t('howToPlayStep2'),
              ),
              const SizedBox(height: 12),
              _GuideRow(
                icon: Icons.emoji_events_rounded,
                color: theme.gold,
                text: s.t('howToPlayStep3'),
              ),
              const SizedBox(height: 20),
              ChunkyButton(
                label: s.t('gotIt'),
                color: theme.accent,
                onPressed: () {
                  AppServices.instance.audio.playSfx(Sfx.modalClose);
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppServices.instance;
    final s = Strings.of(context, eastern: app.settings.easternDigits);
    final game = app.game;
    final chapter = (game.currentLevel - 1) ~/ 10 + 1;

    return Scaffold(
      body: PotionBackdrop(
        child: ListenableBuilder(
          listenable: Listenable.merge([game, app.settings]),
          builder: (context, _) {
            final t = GameThemeData.byId(app.settings.selectedTheme);
            final today = DateTime.now();
            final doneToday = game.dailyDoneOn(today);
            final totalStars =
                game.progress.stars.values.fold<int>(0, (a, b) => a + b);

            return SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Column(
                  children: [
                    // Top carved status plaques.
                    Row(
                      children: [
                        _StatPlaque(
                          icon: Icons.auto_stories_rounded,
                          iconColor: t.accentSecondary,
                          label: s.t('chapter', args: {'n': chapter}),
                          theme: t,
                        ),
                        const Spacer(),
                        _StatPlaque(
                          icon: Icons.star_rounded,
                          iconColor: t.gold,
                          label: s.number(totalStars),
                          theme: t,
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _open(const ShopScreen()),
                          child: _StatPlaque(
                            icon: Icons.monetization_on_rounded,
                            iconColor: t.gold,
                            label: s.number(game.coins),
                            semanticLabel: s.t('coins'),
                            trailingPlus: true,
                            theme: t,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PotionFlaskArt(
                                size: 152,
                                onTap: () => app.audio.playSfx(Sfx.hintSparkle),
                              ),
                              const SizedBox(height: 8),
                              GameCrestTitle(title: s.t('appName'), theme: t),
                              const SizedBox(height: 18),
                              AnimatedBuilder(
                                animation: _glow,
                                builder: (context, child) => Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                        ChunkyButton.radius),
                                    boxShadow: [
                                      BoxShadow(
                                        color: t.accent.withValues(
                                            alpha: 0.24 + 0.34 * _glow.value),
                                        blurRadius: 18 + 16 * _glow.value,
                                        spreadRadius: 2 * _glow.value,
                                      ),
                                    ],
                                  ),
                                  child: child,
                                ),
                                child: SizedBox(
                                  width: 274,
                                  child: ChunkyButton(
                                    label: s.t('playLevel',
                                        args: {'n': game.currentLevel}),
                                    icon: Icons.play_arrow_rounded,
                                    color: t.accent,
                                    minHeight: 66,
                                    onPressed: _play,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Illustrated Daily Challenge & Level Map tiles.
                    Row(
                      children: [
                        Expanded(
                          child: _IllustratedTile(
                            art: const TreasureChestArt(size: 44),
                            title: s.t('dailyChallenge'),
                            subtitle: doneToday
                                ? s.t('streak',
                                    args: {'n': game.streakOn(today)})
                                : s.t('playToday'),
                            badgeIcon: doneToday
                                ? Icons.check_circle_rounded
                                : Icons.local_fire_department_rounded,
                            badgeColor: t.gold,
                            theme: t,
                            onTap: () => _open(const DailyScreen()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _IllustratedTile(
                            art: const ScrollMapArt(size: 44),
                            title: s.t('levelMap'),
                            subtitle: s.t('level',
                                args: {'n': game.highestCompleted}),
                            theme: t,
                            onTap: () => _open(const LevelMapScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Bottom tactile dock.
                    Row(
                      children: [
                        Expanded(
                          child: _DockButton(
                            icon: Icons.storefront_rounded,
                            label: s.t('shop'),
                            theme: t,
                            onTap: () => _open(const ShopScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _DockIconButton(
                          icon: Icons.help_outline_rounded,
                          tooltip: s.t('howToPlay'),
                          theme: t,
                          onTap: () => _showHowToPlay(s, t),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DockButton(
                            icon: Icons.settings_rounded,
                            label: s.t('settings'),
                            theme: t,
                            onTap: () => _open(const SettingsScreen()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatPlaque extends StatelessWidget {
  const _StatPlaque({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.theme,
    this.semanticLabel,
    this.trailingPlus = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final GameThemeData theme;
  final String? semanticLabel;
  final bool trailingPlus;

  @override
  Widget build(BuildContext context) {
    return GamePanel(
      theme: theme,
      radius: 30,
      depth: 3,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18, semanticLabel: semanticLabel),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: theme.textPrimary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (trailingPlus) ...[
            const SizedBox(width: 5),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: theme.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, size: 13, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }
}

class _IllustratedTile extends StatelessWidget {
  const _IllustratedTile({
    required this.art,
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.onTap,
    this.badgeIcon,
    this.badgeColor,
  });

  final Widget art;
  final String title;
  final String subtitle;
  final GameThemeData theme;
  final VoidCallback onTap;
  final IconData? badgeIcon;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: GestureDetector(
        onTap: onTap,
        child: GamePanel(
          theme: theme,
          radius: 20,
          depth: 4,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  art,
                  const Spacer(),
                  if (badgeIcon != null)
                    Icon(badgeIcon, size: 22, color: badgeColor ?? theme.gold),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                  fontSize: 15,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: theme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final GameThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GamePanel(
        theme: theme,
        radius: 18,
        depth: 4,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: theme.textPrimary, size: 21),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  const _DockIconButton({
    required this.icon,
    required this.tooltip,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final GameThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: GamePanel(
          theme: theme,
          radius: 18,
          depth: 4,
          padding: const EdgeInsets.all(12),
          child: Icon(icon, color: theme.gold, size: 24),
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                color: Colors.white, fontSize: 14, height: 1.3),
          ),
        ),
      ],
    );
  }
}
