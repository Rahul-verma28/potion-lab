import 'package:flutter/widgets.dart';

import '../services/settings.dart';

/// UI strings in English and Arabic (spec section 2). Add a language by adding
/// a map to [_tables] and a value to the language setting.
///
/// Placeholders use `{name}`, e.g. "Play Level {n}".
class Strings {
  Strings._(this._table, this._eastern);

  final Map<String, String> _table;
  final bool _eastern;

  static const _en = <String, String>{
    'appName': 'Potion Lab',
    'play': 'Play',
    'playLevel': 'Play Level {n}',
    'level': 'Level {n}',
    'chapter': 'Chapter {n}',
    'dailyChallenge': 'Daily Challenge',
    'levelMap': 'Level Map',
    'shop': 'Shop',
    'settings': 'Settings',
    'coins': 'Coins',
    'back': 'Back',
    'resume': 'Resume',
    'restart': 'Restart',
    'home': 'Home',
    'undo': 'Undo',
    'hint': 'Hint',
    'addTube': 'Add tube',
    'levelComplete': 'Level complete',
    'moves': 'Moves: {n}',
    'bestMoves': 'Best possible: {n}',
    'nextLevel': 'Next level',
    'replay': 'Replay',
    'doubleCoins': 'Double coins',
    'noMoves': 'No moves left',
    'noMovesBody': 'Undo your last pour, add a tube, or restart.',
    'streak': '{n}-day streak',
    'playToday': "Play today's puzzle",
    'chestOpen': "Open today's chest",
    'chestClaimed': 'Chest opened, come back tomorrow',
    'chestCoins': 'You got {n} coins',
    'shopCoins': 'Coins',
    'shopRemoveAds': 'Remove Ads',
    'shopStarter': 'Starter Pack',
    'shopThemes': 'Themes',
    'restorePurchases': 'Restore Purchases',
    'language': 'Language',
    'languageSystem': 'System',
    'languageEnglish': 'English',
    'languageArabic': 'العربية',
    'digits': 'Digits',
    'digitsWestern': 'Western (0-9)',
    'digitsEastern': 'Eastern Arabic (٠-٩)',
    'theme': 'Theme',
    'colorBlind': 'Color-blind patterns',
    'reduceMotion': 'Reduce motion',
    'highContrast': 'High contrast outlines',
    'timer': 'Show timer',
    'sound': 'Sound effects',
    'music': 'Music',
    'haptics': 'Haptics',
    'privacy': 'Privacy and ad consent',
    'rateApp': 'Rate app',
    'version': 'Version {n}',
    'onboardingTap': 'Tap a tube to pick it up',
    'onboardingPour': 'Now tap another tube to pour',
    'onboardingWin': 'Every tube holds one color. Nice!',
    'dailyReady': 'Your daily puzzle is ready',
    'offlineAd': 'Connect to the internet to watch an ad',
    'adNotReady': 'Ad not ready, try again',
    'noHint': 'No hint available',
    'comingSoon': 'Coming soon',
    'costCoins': '{n} coins',
    'howToPlay': 'How to Play',
    'howToPlayStep1': 'Tap a bottle to pick up its top potion.',
    'howToPlayStep2': 'Tap another bottle with the same top color or an empty bottle to pour.',
    'howToPlayStep3': 'Sort every color into its own bottle to seal it with a golden cork!',
    'gotIt': 'Got it!',
    'equip': 'Use',
    'equipped': 'Active',
    'winAmazing': 'Master Alchemist!',
    'winGreat': 'Great Brew!',
    'winGood': 'Potion Complete!',
    'starTarget': '3★ in ≤ {n}',
    'privacyBody': 'Your game progress, stars, coins, and themes are saved locally on your device. Optional ads and store packs are provided via Google AdMob and Google Play.',
    'storeNotConfigured': 'Store prices load automatically once published on Google Play. You can unlock Themes below with coins anytime!',
  };

  static const _ar = <String, String>{
    'appName': 'مختبر الجرعات',
    'play': 'العب',
    'playLevel': 'العب المرحلة {n}',
    'level': 'المرحلة {n}',
    'chapter': 'الفصل {n}',
    'dailyChallenge': 'تحدي اليوم',
    'levelMap': 'خريطة المراحل',
    'shop': 'المتجر',
    'settings': 'الإعدادات',
    'coins': 'العملات',
    'back': 'رجوع',
    'resume': 'متابعة',
    'restart': 'إعادة',
    'home': 'الرئيسية',
    'undo': 'تراجع',
    'hint': 'تلميح',
    'addTube': 'أضف أنبوباً',
    'levelComplete': 'اكتملت المرحلة',
    'moves': 'الحركات: {n}',
    'bestMoves': 'أفضل عدد ممكن: {n}',
    'nextLevel': 'المرحلة التالية',
    'replay': 'إعادة اللعب',
    'doubleCoins': 'ضاعف العملات',
    'noMoves': 'لا توجد حركات متبقية',
    'noMovesBody': 'تراجع عن آخر حركة، أو أضف أنبوباً، أو أعد المرحلة.',
    'streak': 'سلسلة {n} أيام',
    'playToday': 'العب لغز اليوم',
    'chestOpen': 'افتح صندوق اليوم',
    'chestClaimed': 'تم فتح الصندوق، عد غداً',
    'chestCoins': 'حصلت على {n} عملة',
    'shopCoins': 'العملات',
    'shopRemoveAds': 'إزالة الإعلانات',
    'shopStarter': 'حزمة البداية',
    'shopThemes': 'السمات',
    'restorePurchases': 'استعادة المشتريات',
    'language': 'اللغة',
    'languageSystem': 'النظام',
    'languageEnglish': 'English',
    'languageArabic': 'العربية',
    'digits': 'الأرقام',
    'digitsWestern': 'غربية (0-9)',
    'digitsEastern': 'عربية (٠-٩)',
    'theme': 'السمة',
    'colorBlind': 'أنماط عمى الألوان',
    'reduceMotion': 'تقليل الحركة',
    'highContrast': 'حدود عالية التباين',
    'timer': 'إظهار المؤقت',
    'sound': 'المؤثرات الصوتية',
    'music': 'الموسيقى',
    'haptics': 'الاهتزاز',
    'privacy': 'الخصوصية وموافقة الإعلانات',
    'rateApp': 'قيّم التطبيق',
    'version': 'الإصدار {n}',
    'onboardingTap': 'انقر على أنبوب لترفعه',
    'onboardingPour': 'الآن انقر على أنبوب آخر لتصب',
    'onboardingWin': 'كل أنبوب يحتوي لوناً واحداً. أحسنت!',
    'dailyReady': 'لغز اليوم جاهز',
    'offlineAd': 'اتصل بالإنترنت لمشاهدة إعلان',
    'adNotReady': 'الإعلان غير جاهز، حاول مرة أخرى',
    'noHint': 'لا يوجد تلميح متاح',
    'comingSoon': 'قريباً',
    'costCoins': '{n} عملة',
    'howToPlay': 'طريقة اللعب',
    'howToPlayStep1': 'انقر على زجاجة لالتقاط الجرعة العلوية.',
    'howToPlayStep2': 'انقر على زجاجة بنفس اللون العلوي أو زجاجة فارغة للصب.',
    'howToPlayStep3': 'رتّب كل لون في زجاجته الخاصة لإغلاقها بسدادة ذهبية!',
    'gotIt': 'فهمت!',
    'equip': 'استخدم',
    'equipped': 'مفعّل',
    'winAmazing': 'خيميائي بارع!',
    'winGreat': 'تحضير رائع!',
    'winGood': 'اكتملت الجرعة!',
    'starTarget': '٣★ في ≤ {n}',
    'privacyBody': 'يتم حفظ تقدمك والنجوم والعملات والسمات محلياً على جهازك. الإعلانات الاختيارية ومشتريات المتجر تتم عبر Google AdMob وGoogle Play.',
    'storeNotConfigured': 'تظهر أسعار المتجر تلقائياً بعد النشر على Google Play. يمكنك فتح السمات بالعملات في أي وقت!',
  };

  /// Strings for the locale the app is showing in. Digits follow the setting.
  static Strings of(BuildContext context, {bool eastern = false}) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Strings._(isArabic ? _ar : _en, eastern);
  }

  /// Plain lookup with placeholders filled in. Numbers in arguments are
  /// converted to Eastern Arabic digits when the setting asks for them.
  String t(String key, {Map<String, Object>? args}) {
    var s = _table[key] ?? _en[key] ?? key;
    if (args != null) {
      args.forEach((name, value) {
        final text = value is int ? number(value) : value.toString();
        s = s.replaceAll('{$name}', text);
      });
    }
    return s;
  }

  /// Formats an integer with the chosen digit style.
  String number(int n) => _eastern ? toEasternDigits(n) : '$n';

  /// Converts an integer to Eastern Arabic digits (٠-٩).
  static String toEasternDigits(int n) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    final s = n.toString();
    final out = StringBuffer();
    for (final ch in s.split('')) {
      final i = western.indexOf(ch);
      out.write(i >= 0 ? eastern[i] : ch);
    }
    return out.toString();
  }

  /// Locale for a language setting. System returns null (follow the device).
  static Locale? localeFor(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.system:
        return null;
      case AppLanguage.en:
        return const Locale('en');
      case AppLanguage.ar:
        return const Locale('ar');
    }
  }
}
