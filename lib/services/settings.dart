import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Player settings. Defaults follow the spec: music 40%, effects 80%, sound,
/// music and haptics on, language follows the device, Western digits.
class AppSettings extends ChangeNotifier {
  AppSettings({
    this.sfxEnabled = true,
    this.musicEnabled = true,
    this.hapticsEnabled = true,
    this.musicVolume = 0.4,
    this.sfxVolume = 0.8,
    this.language = AppLanguage.system,
    this.easternDigits = false,
    this.colorBlindPatterns = false,
    this.reduceMotion = false,
    this.showTimer = false,
    this.highContrast = false,
    this.selectedTheme = 'potion_lab',
  });

  bool sfxEnabled;
  bool musicEnabled;
  bool hapticsEnabled;
  double musicVolume;
  double sfxVolume;
  AppLanguage language;
  bool easternDigits;
  bool colorBlindPatterns;
  bool reduceMotion;
  bool showTimer;
  bool highContrast;
  String selectedTheme;

  static const _kSfx = 'sfx_enabled';
  static const _kMusic = 'music_enabled';
  static const _kHaptics = 'haptics_enabled';
  static const _kMusicVol = 'music_volume';
  static const _kSfxVol = 'sfx_volume';
  static const _kLang = 'language';
  static const _kEastern = 'eastern_digits';
  static const _kPatterns = 'color_blind_patterns';
  static const _kReduce = 'reduce_motion';
  static const _kTimer = 'show_timer';
  static const _kContrast = 'high_contrast';
  static const _kTheme = 'selected_theme';

  /// Loads saved values. Missing keys keep the defaults.
  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      sfxEnabled: p.getBool(_kSfx) ?? true,
      musicEnabled: p.getBool(_kMusic) ?? true,
      hapticsEnabled: p.getBool(_kHaptics) ?? true,
      musicVolume: p.getDouble(_kMusicVol) ?? 0.4,
      sfxVolume: p.getDouble(_kSfxVol) ?? 0.8,
      language: AppLanguage.values.byName(p.getString(_kLang) ?? 'system'),
      easternDigits: p.getBool(_kEastern) ?? false,
      colorBlindPatterns: p.getBool(_kPatterns) ?? false,
      reduceMotion: p.getBool(_kReduce) ?? false,
      showTimer: p.getBool(_kTimer) ?? false,
      highContrast: p.getBool(_kContrast) ?? false,
      selectedTheme: p.getString(_kTheme) ?? 'potion_lab',
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kSfx, sfxEnabled);
    await p.setBool(_kMusic, musicEnabled);
    await p.setBool(_kHaptics, hapticsEnabled);
    await p.setDouble(_kMusicVol, musicVolume);
    await p.setDouble(_kSfxVol, sfxVolume);
    await p.setString(_kLang, language.name);
    await p.setBool(_kEastern, easternDigits);
    await p.setBool(_kPatterns, colorBlindPatterns);
    await p.setBool(_kReduce, reduceMotion);
    await p.setBool(_kTimer, showTimer);
    await p.setBool(_kContrast, highContrast);
    await p.setString(_kTheme, selectedTheme);
  }

  /// Changes settings and notifies listeners. Call [save] to persist.
  void update({
    bool? sfxEnabled,
    bool? musicEnabled,
    bool? hapticsEnabled,
    double? musicVolume,
    double? sfxVolume,
    AppLanguage? language,
    bool? easternDigits,
    bool? colorBlindPatterns,
    bool? reduceMotion,
    bool? showTimer,
    bool? highContrast,
    String? selectedTheme,
  }) {
    this.sfxEnabled = sfxEnabled ?? this.sfxEnabled;
    this.musicEnabled = musicEnabled ?? this.musicEnabled;
    this.hapticsEnabled = hapticsEnabled ?? this.hapticsEnabled;
    this.musicVolume = (musicVolume ?? this.musicVolume).clamp(0.0, 1.0);
    this.sfxVolume = (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0);
    this.language = language ?? this.language;
    this.easternDigits = easternDigits ?? this.easternDigits;
    this.colorBlindPatterns = colorBlindPatterns ?? this.colorBlindPatterns;
    this.reduceMotion = reduceMotion ?? this.reduceMotion;
    this.showTimer = showTimer ?? this.showTimer;
    this.highContrast = highContrast ?? this.highContrast;
    this.selectedTheme = selectedTheme ?? this.selectedTheme;
    notifyListeners();
  }
}

/// Language choice in Settings (spec section 5).
enum AppLanguage { system, en, ar }
