import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/strings.dart';
import 'services/app_services.dart';
import 'screens/splash_screen.dart';
import 'theme/game_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppServices.instance = await AppServices.create();
  runApp(const PotionLabApp());
}

class PotionLabApp extends StatefulWidget {
  const PotionLabApp({super.key});

  @override
  State<PotionLabApp> createState() => _PotionLabAppState();
}

/// Pauses audio when the app leaves the foreground and resumes on return.
/// Rebuilds the MaterialApp when the language setting changes, so Arabic
/// switches the whole layout to right-to-left.
class _PotionLabAppState extends State<PotionLabApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppServices.instance.settings.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppServices.instance.settings.removeListener(_rebuild);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = AppServices.instance.audio;
    if (state == AppLifecycleState.resumed) {
      audio.onForeground();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      audio.onBackground();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.instance.settings;
    final gameTheme = GameThemeData.byId(settings.selectedTheme);
    return MaterialApp(
      title: 'Potion Lab',
      debugShowCheckedModeBanner: false,
      // Null follows the device language. Arabic gets full RTL mirroring.
      locale: Strings.localeFor(settings.language),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: gameTheme.accent,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'Cairo',
      ),
      home: const SplashScreen(),
    );
  }
}
