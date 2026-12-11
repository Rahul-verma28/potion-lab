import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/board.dart';
import '../core/generator.dart';
import '../core/level_repository.dart';
import '../core/level_session.dart';
import '../game/motion.dart';
import '../game/potion_game.dart';
import '../l10n/strings.dart';
import '../services/ad_service.dart';
import '../services/app_services.dart';
import '../services/audio_service.dart';
import '../services/game_state.dart';
import '../theme/game_theme.dart';
import '../widgets/chunky_button.dart';
import '../widgets/game_panel.dart';
import '../widgets/potion_backdrop.dart';

/// One level being played: either a numbered level or a daily puzzle.
class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key, this.levelId, this.daily, this.dailyDay})
      : assert(levelId != null || daily != null);

  final int? levelId;
  final Level? daily;
  final DateTime? dailyDay;

  bool get isDaily => daily != null;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with TickerProviderStateMixin {
  LevelSession? _session;
  PotionGame? _game;
  Level? _level;
  int _levelCount = 0;
  String? _error;
  Move? _hint;
  bool _winShown = false;
  bool _noMovesShown = false;
  int _lastEarned = 0;
  bool _doubled = false;

  final Stopwatch _clock = Stopwatch();
  Timer? _ticker;

  late final AnimationController _arrow = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: Motion.reduce ? 500 : 800),
  )..repeat(reverse: true);

  AppServices get _app => AppServices.instance;

  GameThemeData get _theme => GameThemeData.byId(_app.settings.selectedTheme);

  bool get _onboarding =>
      !widget.isDaily &&
      widget.levelId != null &&
      widget.levelId! <= 3 &&
      !_app.game.onboardingDone;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _arrow.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.daily != null) {
      _startLevel(widget.daily!);
      return;
    }
    try {
      final repo = await LevelRepository.shared();
      final level = repo.levelAt(widget.levelId!);
      if (!mounted) return;
      _levelCount = repo.count;
      _startLevel(level);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load level: $e');
    }
  }

  void _startLevel(Level level) {
    final session = LevelSession(level);
    _level = level;
    setState(() {
      _session = session;
      _game = PotionGame(
        session,
        onTapResult: _onTap,
        audio: _app.audio,
        settings: _app.settings,
      );
      _hint = null;
      _winShown = false;
      _noMovesShown = false;
      _doubled = false;
      _lastEarned = 0;
    });
    _clock
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _app.audio.playMusic(Music.gameplay);
  }

  void _setHint(Move? hint) {
    _hint = hint;
    _game?.activeHint = hint;
  }

  void _onTap(TapResult result) {
    if (result.outcome == TapOutcome.invalid && _app.settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    setState(() => _setHint(null));
    _checkEnd();
  }

  void _checkEnd() {
    final s = _session!;
    if (s.status == LevelStatus.won && !_winShown) {
      _winShown = true;
      _clock.stop();
      final audio = _app.audio;
      audio.stopMusic();
      audio.playStinger();
      audio.playSfx(Sfx.winFanfare);
      _recordWin();
      Future<void>.delayed(
        Motion.reduce
            ? const Duration(milliseconds: 500)
            : const Duration(milliseconds: 1200),
        () {
          if (mounted) _showWin();
        },
      );
    } else if (s.status == LevelStatus.noMoves && !_noMovesShown) {
      _noMovesShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNoMoves());
    }
  }

  Future<void> _recordWin() async {
    final s = _session!;
    if (widget.isDaily) {
      _lastEarned = 0;
      await _app.game.completeDaily(widget.dailyDay ?? DateTime.now());
    } else {
      _lastEarned = await _app.game.recordWin(widget.levelId!, s.stars);
      if (widget.levelId == 3 && !_app.game.onboardingDone) {
        await _app.game.markOnboardingDone();
      }
    }
    if (mounted) setState(() {});
  }

  void _refresh(VoidCallback action) {
    setState(() {
      action();
      _setHint(null);
    });
    _checkEnd();
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<RewardOutcome> _rewarded() async {
    final outcome = await _app.ads.showRewarded();
    if (!mounted) return outcome;
    final s = Strings.of(context, eastern: _app.settings.easternDigits);
    if (outcome == RewardOutcome.offline) {
      _showSnack(s.t('offlineAd'));
    } else if (outcome == RewardOutcome.notReady) {
      _showSnack(s.t('adNotReady'));
    }
    return outcome;
  }

  Future<void> _adUndo() async {
    if (await _rewarded() == RewardOutcome.rewarded) {
      _refresh(() => _session!.undo(useAd: true));
    }
  }

  Future<void> _adHint() async {
    if (await _rewarded() == RewardOutcome.rewarded) {
      final s = _session!;
      final hint = s.hint(useAd: true);
      setState(() => _setHint(hint));
    }
  }

  void _doHint() {
    final s = _session!;
    final hint = s.hint();
    if (hint != null) {
      _app.audio.playSfx(Sfx.hintSparkle);
      setState(() => _setHint(hint));
      return;
    }
    if (s.hintsLeft == 0) {
      _adHint();
      return;
    }
    _showSnack(Strings.of(context).t('noHint'));
  }

  Future<void> _addTube() async {
    final s = _session!;
    if (s.addTubesLeft > 0) {
      _refresh(() => s.addTube());
      return;
    }
    if (await _app.game.spendCoins(GameState.addTubeCost)) {
      _refresh(() => s.addTube(useAd: true));
      return;
    }
    if (await _rewarded() == RewardOutcome.rewarded) {
      _refresh(() => s.addTube(useAd: true));
    }
  }

  void _showWin() {
    final s = _session!;
    final str = Strings.of(context, eastern: _app.settings.easternDigits);
    final t = _theme;
    final praiseKey = s.stars >= 3
        ? 'winAmazing'
        : (s.stars == 2 ? 'winGreat' : 'winGood');

    _showModal(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          child: GamePanel(
            theme: t,
            elevated: true,
            radius: 26,
            borderColor: t.gold.withValues(alpha: 0.8),
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  str.t(praiseKey),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    color: t.gold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  str.t('levelComplete'),
                  style: TextStyle(
                    fontSize: 14,
                    color: t.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    _SunburstGlow(color: t.gold),
                    _StarRow(stars: s.stars),
                  ],
                ),
                const SizedBox(height: 14),
                GamePanel(
                  theme: t,
                  radius: 16,
                  depth: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Column(
                    children: [
                      Text(
                        str.t('moves', args: {'n': s.moves}),
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        str.t('bestMoves', args: {'n': s.level.optimal}),
                        style: TextStyle(color: t.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (_lastEarned > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: t.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: t.gold.withValues(alpha: 0.7)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.monetization_on_rounded,
                            color: t.gold, size: 24),
                        const SizedBox(width: 6),
                        Text(
                          '+${str.number(_lastEarned)}',
                          style: TextStyle(
                            color: t.gold,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (widget.isDaily)
                  ChunkyButton(
                    label: str.t('home'),
                    icon: Icons.home_rounded,
                    color: t.accent,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).pop();
                    },
                  )
                else if ((widget.levelId ?? 0) < _levelCount)
                  ChunkyButton(
                    label: str.t('nextLevel'),
                    icon: Icons.arrow_forward_rounded,
                    color: t.accent,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _next();
                    },
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (!widget.isDaily && _lastEarned > 0 && !_doubled)
                      Expanded(
                        child: ChunkyButton(
                          minHeight: 46,
                          color: t.accentSecondary,
                          icon: Icons.ondemand_video,
                          label: str.t('doubleCoins'),
                          onPressed: () async {
                            if (await _rewarded() == RewardOutcome.rewarded) {
                              _doubled = true;
                              await _app.game.addCoins(_lastEarned);
                              if (mounted) {
                                setState(() => _lastEarned *= 2);
                                setDialogState(() {});
                              }
                            }
                          },
                        ),
                      ),
                    if (!widget.isDaily && _lastEarned > 0 && !_doubled)
                      const SizedBox(width: 8),
                    Expanded(
                      child: ChunkyButton(
                        minHeight: 46,
                        color: const Color(0xFF4F5D75),
                        icon: Icons.refresh_rounded,
                        label: str.t('replay'),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _replay();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _next() async {
    final id = widget.levelId!;
    await _app.ads.maybeShowInterstitial(
      completedLevel: id,
      now: DateTime.now(),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => GameplayScreen(levelId: id + 1)),
    );
  }

  void _replay() {
    _session!.restart();
    _startLevel(_level!);
  }

  void _showNoMoves() {
    final str = Strings.of(context, eastern: _app.settings.easternDigits);
    final t = _theme;
    _showModal(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GamePanel(
          theme: t,
          elevated: true,
          radius: 24,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hourglass_empty_rounded, color: t.gold, size: 44),
              const SizedBox(height: 10),
              Text(
                str.t('noMoves'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                str.t('noMovesBody'),
                textAlign: TextAlign.center,
                style: TextStyle(color: t.textMuted),
              ),
              const SizedBox(height: 18),
              ChunkyButton(
                label: str.t('addTube'),
                icon: Icons.add_circle_outline_rounded,
                color: t.accentSecondary,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _addTube();
                },
              ),
              const SizedBox(height: 10),
              ChunkyButton(
                label: str.t('restart'),
                icon: Icons.refresh_rounded,
                color: t.accent,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _replay();
                },
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _adUndo();
                },
                child: Text(str.t('undo'),
                    style: TextStyle(
                        color: t.gold, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showModal({
    required BuildContext context,
    bool barrierDismissible = true,
    required WidgetBuilder builder,
  }) async {
    final audio = _app.audio;
    audio.playSfx(Sfx.modalOpen);
    audio.setDucked(true);
    await showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: builder,
    );
    await audio.setDucked(false);
    audio.playSfx(Sfx.modalClose);
  }

  void _leave() {
    _app.audio.playMusic(Music.menu);
    Navigator.of(context).pop();
  }

  String _elapsed() {
    final secs = _clock.elapsed.inSeconds;
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final sec = (secs % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    final str = Strings.of(context, eastern: _app.settings.easternDigits);
    final t = _theme;
    final title = widget.isDaily
        ? str.t('dailyChallenge')
        : str.t('level', args: {'n': widget.levelId!});

    return Scaffold(
      body: PotionBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Top HUD header.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _leave,
                      child: GamePanel(
                        theme: t,
                        radius: 24,
                        depth: 3,
                        padding: const EdgeInsets.all(9),
                        child: const Icon(Icons.arrow_back_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          if (s != null)
                            _StarMeter(
                              moves: s.moves,
                              optimal: s.level.optimal,
                              theme: t,
                            ),
                        ],
                      ),
                    ),
                    if (s != null && _app.settings.showTimer) ...[
                      _HudPill(
                        text: _elapsed(),
                        icon: Icons.timer_outlined,
                        theme: t,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (s != null)
                      _HudPill(
                        text: str.t('moves', args: {'n': s.moves}),
                        theme: t,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      )
                    : (s == null || _game == null)
                        ? const Center(child: CircularProgressIndicator())
                        : Stack(
                            children: [
                              Positioned.fill(
                                  child: GameWidget(game: _game!)),
                              if (_onboarding) _onboardingHint(str, s, t),
                            ],
                          ),
              ),
              if (_hint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: GamePanel(
                    theme: t,
                    radius: 20,
                    depth: 2,
                    borderColor: t.gold,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    child: Text(
                      '${str.number(_hint!.from + 1)} → ${str.number(_hint!.to + 1)}',
                      style: TextStyle(
                        color: t.gold,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              if (s != null)
                _ActionBar(
                  theme: t,
                  strings: str,
                  undosLeft: s.undosLeft,
                  hintsLeft: s.hintsLeft,
                  addTubesLeft: s.addTubesLeft,
                  canUndo: s.canUndo,
                  onUndo: () {
                    if (s.undosLeft > 0) {
                      _app.audio.playSfx(Sfx.undoWhoosh);
                      _refresh(() => s.undo());
                    } else {
                      _adUndo();
                    }
                  },
                  onHint: _doHint,
                  onRestart: () {
                    _app.audio.playSfx(Sfx.buttonTap);
                    _refresh(_session!.restart);
                  },
                  onAddTube: _addTube,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _onboardingHint(Strings str, LevelSession s, GameThemeData t) {
    final text = s.selected == -1
        ? str.t('onboardingTap')
        : str.t('onboardingPour');
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: IgnorePointer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GamePanel(
                theme: t,
                elevated: true,
                radius: 20,
                depth: 3,
                borderColor: t.gold,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _arrow,
                builder: (context, _) => Transform.translate(
                  offset: Offset(0, 6 * _arrow.value),
                  child: Icon(Icons.arrow_downward_rounded,
                      size: 32, color: t.gold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visual 3-star progress meter so players of any age immediately see
/// whether they are on pace for 3★, 2★, or 1★.
class _StarMeter extends StatelessWidget {
  const _StarMeter({
    required this.moves,
    required this.optimal,
    required this.theme,
  });

  final int moves;
  final int optimal;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    final threeCap = optimal + 2;
    final twoCap = optimal + 6;
    final currentStars = moves <= threeCap ? 3 : (moves <= twoCap ? 2 : 1);
    final maxBar = (twoCap + 4).toDouble();
    final remaining = (1.0 - moves / maxBar).clamp(0.12, 1.0);

    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              Icons.star_rounded,
              size: 15,
              color: i < currentStars ? theme.gold : Colors.white24,
            ),
          const SizedBox(width: 6),
          SizedBox(
            width: 74,
            height: 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  Container(color: Colors.white12),
                  FractionallySizedBox(
                    widthFactor: remaining,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [theme.gold, theme.accent],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SunburstGlow extends StatefulWidget {
  const _SunburstGlow({required this.color});
  final Color color;

  @override
  State<_SunburstGlow> createState() => _SunburstGlowState();
}

class _SunburstGlowState extends State<_SunburstGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void initState() {
    super.initState();
    if (!Motion.reduce) _spin.repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _spin,
      builder: (context, _) => Transform.rotate(
        angle: Motion.reduce ? 0 : _spin.value * 2 * math.pi,
        child: CustomPaint(
          size: const Size(150, 74),
          painter: _RaysPainter(color: widget.color),
        ),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  const _RaysPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = color.withValues(alpha: 0.16);
    for (var i = 0; i < 10; i++) {
      final a = i * (2 * math.pi / 10);
      final p = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + math.cos(a - 0.12) * 76,
            center.dy + math.sin(a - 0.12) * 76)
        ..lineTo(center.dx + math.cos(a + 0.12) * 76,
            center.dy + math.sin(a + 0.12) * 76)
        ..close();
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter oldDelegate) => false;
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    required this.text,
    required this.theme,
    this.icon,
  });

  final String text;
  final GameThemeData theme;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GamePanel(
      theme: theme,
      radius: 24,
      depth: 3,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: theme.accentSecondary, size: 16),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.theme,
    required this.strings,
    required this.undosLeft,
    required this.hintsLeft,
    required this.addTubesLeft,
    required this.canUndo,
    required this.onUndo,
    required this.onHint,
    required this.onRestart,
    required this.onAddTube,
  });

  final GameThemeData theme;
  final Strings strings;
  final int undosLeft;
  final int hintsLeft;
  final int addTubesLeft;
  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onHint;
  final VoidCallback onRestart;
  final VoidCallback onAddTube;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              theme: theme,
              icon: Icons.undo_rounded,
              accent: const Color(0xFF56B4E9),
              label: strings.t('undo'),
              badge: undosLeft > 0 ? strings.number(undosLeft) : null,
              adBadge: undosLeft == 0,
              onPressed: (canUndo || undosLeft == 0) ? onUndo : null,
            ),
          ),
          Expanded(
            child: _ActionButton(
              theme: theme,
              icon: Icons.lightbulb_rounded,
              accent: theme.gold,
              label: strings.t('hint'),
              badge: hintsLeft > 0 ? strings.number(hintsLeft) : null,
              adBadge: hintsLeft == 0,
              onPressed: onHint,
            ),
          ),
          Expanded(
            child: _ActionButton(
              theme: theme,
              icon: Icons.refresh_rounded,
              accent: const Color(0xFFFF8FA3),
              label: strings.t('restart'),
              badge: null,
              onPressed: onRestart,
            ),
          ),
          Expanded(
            child: _ActionButton(
              theme: theme,
              icon: Icons.add_circle_outline_rounded,
              accent: theme.accentSecondary,
              label: strings.t('addTube'),
              badge: addTubesLeft > 0 ? strings.number(addTubesLeft) : null,
              adBadge: addTubesLeft == 0,
              onPressed: onAddTube,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.theme,
    required this.icon,
    required this.accent,
    required this.label,
    required this.badge,
    required this.onPressed,
    this.adBadge = false,
  });

  final GameThemeData theme;
  final IconData icon;
  final Color accent;
  final String label;
  final String? badge;
  final bool adBadge;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onPressed,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.45,
          child: GamePanel(
            theme: theme,
            radius: 16,
            depth: 4,
            borderColor: enabled
                ? accent.withValues(alpha: 0.65)
                : Colors.white24,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 22, color: accent),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                if (adBadge || badge != null)
                  Positioned(
                    top: -12,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: adBadge ? theme.gold : accent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: adBadge
                          ? const Icon(Icons.ondemand_video,
                              size: 12, color: Colors.black87)
                          : Text(
                              badge!,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: Colors.black87,
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          _PopStar(
            delay: Duration(milliseconds: Motion.reduce ? i * 175 : i * 350),
            earned: i < stars,
          ),
      ],
    );
  }
}

class _PopStar extends StatefulWidget {
  const _PopStar({required this.delay, required this.earned});

  final Duration delay;
  final bool earned;

  @override
  State<_PopStar> createState() => _PopStarState();
}

class _PopStarState extends State<_PopStar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: Motion.reduce ? 175 : 350),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: 1.25)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.25, end: 1.0)
          .chain(CurveTween(curve: Curves.easeIn)),
      weight: 1,
    ),
  ]).animate(_c);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (!mounted) return;
      _c.forward();
      if (widget.earned) AppServices.instance.audio.playSfx(Sfx.starChime);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) => Transform.scale(
        scale: _c.isAnimating || _c.isCompleted ? _scale.value : 0,
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Icon(
          Icons.star_rounded,
          size: 52,
          color: widget.earned
              ? const Color(0xFFFFCF56)
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
    );
  }
}
