import 'dart:async';

import 'package:flutter/material.dart';

import '../game/motion.dart';
import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../theme/game_theme.dart';
import '../widgets/potion_backdrop.dart';
import '../widgets/potion_flask_art.dart';
import 'home_screen.dart';

/// Two-second splash with the brass-mounted bubbling flask and title crest.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), _goHome);
    // Consent form needs an open screen, so ask after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppServices.instance.ads.requestConsent();
    });
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration(milliseconds: Motion.reduce ? 125 : 300),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppServices.instance;
    final s = Strings.of(context, eastern: app.settings.easternDigits);
    final theme = GameThemeData.byId(app.settings.selectedTheme);
    return Scaffold(
      body: PotionBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PotionFlaskArt(size: 168),
              const SizedBox(height: 18),
              GameCrestTitle(title: s.t('appName'), theme: theme, fontSize: 32),
              const SizedBox(height: 26),
              SizedBox(
                width: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: AlwaysStoppedAnimation<Color>(theme.gold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
