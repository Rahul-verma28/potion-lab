import 'package:flutter/material.dart';

import '../game/motion.dart';
import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../services/game_state.dart';
import '../services/settings.dart';
import '../theme/game_theme.dart';
import '../widgets/chunky_button.dart';
import '../widgets/game_panel.dart';
import '../widgets/potion_backdrop.dart';

/// Settings screen matching the active world theme. Every change saves at once.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const appVersion = '1.0.0 (1)';

  @override
  Widget build(BuildContext context) {
    final app = AppServices.instance;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: ListenableBuilder(
          listenable: app.settings,
          builder: (context, _) {
            final s = Strings.of(context, eastern: app.settings.easternDigits);
            return Text(
              s.t('settings'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            );
          },
        ),
      ),
      body: PotionBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([app.settings, app.game]),
            builder: (context, _) {
              final settings = app.settings;
              final t = GameThemeData.byId(settings.selectedTheme);
              final s = Strings.of(context, eastern: settings.easternDigits);

              Future<void> change({
                bool? sfx,
                bool? music,
                bool? haptics,
                AppLanguage? language,
                bool? eastern,
                bool? patterns,
                bool? reduce,
                bool? timer,
                bool? contrast,
                String? selectedTheme,
              }) async {
                settings.update(
                  sfxEnabled: sfx,
                  musicEnabled: music,
                  hapticsEnabled: haptics,
                  language: language,
                  easternDigits: eastern,
                  colorBlindPatterns: patterns,
                  reduceMotion: reduce,
                  showTimer: timer,
                  highContrast: contrast,
                  selectedTheme: selectedTheme,
                );
                if (reduce != null) Motion.reduce = reduce;
                await settings.save();
                if (music != null) await app.audio.applySettings();
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _Section(title: s.t('sound'), theme: t),
                  GamePanel(
                    theme: t,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          secondary: Icon(Icons.volume_up_rounded,
                              color: t.accentSecondary),
                          title: Text(s.t('sound')),
                          value: settings.sfxEnabled,
                          onChanged: (v) => change(sfx: v),
                        ),
                        SwitchListTile(
                          secondary:
                              Icon(Icons.music_note_rounded, color: t.accent),
                          title: Text(s.t('music')),
                          value: settings.musicEnabled,
                          onChanged: (v) => change(music: v),
                        ),
                        SwitchListTile(
                          secondary:
                              Icon(Icons.vibration_rounded, color: t.gold),
                          title: Text(s.t('haptics')),
                          value: settings.hapticsEnabled,
                          onChanged: (v) => change(haptics: v),
                        ),
                      ],
                    ),
                  ),
                  _Section(title: s.t('language'), theme: t),
                  GamePanel(
                    theme: t,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.language_rounded,
                              color: t.accentSecondary),
                          title: Text(s.t('language')),
                          trailing: DropdownButton<AppLanguage>(
                            value: settings.language,
                            dropdownColor: t.surfaceElevated,
                            underline: const SizedBox.shrink(),
                            items: [
                              DropdownMenuItem(
                                  value: AppLanguage.system,
                                  child: Text(s.t('languageSystem'))),
                              DropdownMenuItem(
                                  value: AppLanguage.en,
                                  child: Text(s.t('languageEnglish'))),
                              DropdownMenuItem(
                                  value: AppLanguage.ar,
                                  child: Text(s.t('languageArabic'))),
                            ],
                            onChanged: (v) {
                              if (v != null) change(language: v);
                            },
                          ),
                        ),
                        ListTile(
                          leading: Icon(Icons.pin_rounded, color: t.accent),
                          title: Text(s.t('digits')),
                          trailing: DropdownButton<bool>(
                            value: settings.easternDigits,
                            dropdownColor: t.surfaceElevated,
                            underline: const SizedBox.shrink(),
                            items: [
                              DropdownMenuItem(
                                  value: false,
                                  child: Text(s.t('digitsWestern'))),
                              DropdownMenuItem(
                                  value: true,
                                  child: Text(s.t('digitsEastern'))),
                            ],
                            onChanged: (v) {
                              if (v != null) change(eastern: v);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Section(title: s.t('theme'), theme: t),
                  GamePanel(
                    theme: t,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final themeData in GameThemeData.all)
                          ListTile(
                            leading: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    themeData.accent,
                                    themeData.accentSecondary
                                  ],
                                ),
                                border: Border.all(color: Colors.white54),
                              ),
                            ),
                            title: Text(themeData.name),
                            subtitle: Text(
                              themeData.subtitle,
                              style:
                                  TextStyle(color: t.textMuted, fontSize: 12),
                            ),
                            trailing: settings.selectedTheme == themeData.id
                                ? Icon(Icons.check_circle_rounded,
                                    color: t.gold)
                                : (app.game.ownsTheme(themeData.id)
                                    ? const Icon(Icons.radio_button_unchecked)
                                    : const Icon(Icons.lock_outline_rounded)),
                            onTap: app.game.ownsTheme(themeData.id)
                                ? () => change(selectedTheme: themeData.id)
                                : () =>
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(s.t('costCoins',
                                            args: {'n': GameState.themeCost})),
                                      ),
                                    ),
                          ),
                      ],
                    ),
                  ),
                  _Section(title: s.t('colorBlind'), theme: t),
                  GamePanel(
                    theme: t,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          secondary:
                              Icon(Icons.category_rounded, color: t.gold),
                          title: Text(s.t('colorBlind')),
                          value: settings.colorBlindPatterns,
                          onChanged: (v) => change(patterns: v),
                        ),
                        SwitchListTile(
                          secondary: Icon(Icons.motion_photos_off_rounded,
                              color: t.accentSecondary),
                          title: Text(s.t('reduceMotion')),
                          value: settings.reduceMotion,
                          onChanged: (v) => change(reduce: v),
                        ),
                        SwitchListTile(
                          secondary:
                              Icon(Icons.contrast_rounded, color: t.accent),
                          title: Text(s.t('highContrast')),
                          value: settings.highContrast,
                          onChanged: (v) => change(contrast: v),
                        ),
                        SwitchListTile(
                          secondary:
                              Icon(Icons.timer_outlined, color: t.gold),
                          title: Text(s.t('timer')),
                          value: settings.showTimer,
                          onChanged: (v) => change(timer: v),
                        ),
                      ],
                    ),
                  ),
                  _Section(title: s.t('privacy'), theme: t),
                  GamePanel(
                    theme: t,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          title: Text(s.t('privacy')),
                          leading: const Icon(Icons.privacy_tip_outlined),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              backgroundColor: Colors.transparent,
                              child: GamePanel(
                                theme: t,
                                elevated: true,
                                radius: 24,
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.privacy_tip_rounded,
                                        color: t.gold, size: 36),
                                    const SizedBox(height: 10),
                                    Text(
                                      s.t('privacy'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      s.t('privacyBody'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: t.textMuted),
                                    ),
                                    const SizedBox(height: 16),
                                    ChunkyButton(
                                      label: s.t('gotIt'),
                                      color: t.accent,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        ListTile(
                          title: const Text('Ad choices'),
                          leading: const Icon(Icons.ads_click_rounded),
                          onTap: () => app.ads.showPrivacyOptions(),
                        ),
                        ListTile(
                          title: Text(s.t('restorePurchases')),
                          leading: const Icon(Icons.restore_rounded),
                          onTap: () => app.purchases.restore(),
                        ),
                        ListTile(
                          title: Text(s.t('rateApp')),
                          leading: const Icon(Icons.star_outline_rounded),
                          onTap: () =>
                              ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.t('comingSoon'))),
                          ),
                        ),
                        ListTile(
                          leading: const Icon(Icons.info_outline_rounded),
                          title: Text(s.t('version', args: {'n': appVersion})),
                        ),
                      ],
                    ),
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.theme});
  final String title;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
      child: Text(
        title,
        style: TextStyle(
          color: theme.gold,
          fontWeight: FontWeight.w800,
          fontSize: 14,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
