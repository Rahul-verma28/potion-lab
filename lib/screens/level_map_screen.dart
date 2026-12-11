import 'package:flutter/material.dart';

import '../core/level_repository.dart';
import '../game/motion.dart';
import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../theme/game_theme.dart';
import '../widgets/chunky_button.dart';
import '../widgets/game_panel.dart';
import '../widgets/potion_backdrop.dart';
import 'gameplay_screen.dart';

/// Vertical winding trail of levels with carved chapter plaques, brass-rimmed
/// path connectors, glowing current level beacon, and stars.
class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({super.key});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  final ScrollController _scroll = ScrollController();
  LevelRepository? _repo;

  static const double _nodeRow = 96;
  static const double _banner = 62;

  @override
  void initState() {
    super.initState();
    LevelRepository.shared().then((r) {
      if (!mounted) return;
      setState(() => _repo = r);
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    });
  }

  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    final current = AppServices.instance.game.currentLevel;
    final chapter = (current - 1) ~/ 10;
    final offset =
        chapter * (_banner + 10 * _nodeRow) + ((current - 1) % 10) * _nodeRow;
    _scroll.jumpTo(offset.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _offsetFor(int within) => (within.isEven ? -1 : 1) * 62.0;

  void _showPreview(int id, GameThemeData t) {
    final app = AppServices.instance;
    final s = Strings.of(context, eastern: app.settings.easternDigits);
    final stars = app.game.progress.bestStars(id);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: GamePanel(
          theme: t,
          elevated: true,
          radius: 26,
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.t('level', args: {'n': id}),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.star_rounded,
                        size: 38,
                        color: i < stars ? t.gold : Colors.white24,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              ChunkyButton(
                label: s.t('play'),
                icon: Icons.play_arrow_rounded,
                color: t.accent,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => GameplayScreen(levelId: id),
                  ));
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
    final t = GameThemeData.byId(app.settings.selectedTheme);
    final repo = _repo;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          s.t('levelMap'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: PotionBackdrop(
        child: SafeArea(
          child: repo == null
              ? const Center(child: CircularProgressIndicator())
              : ListenableBuilder(
                  listenable: app.game,
                  builder: (context, _) {
                    final game = app.game;
                    final chapters = (repo.count + 9) ~/ 10;
                    return ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: chapters * 11,
                      itemBuilder: (context, index) {
                        final chapter = index ~/ 11;
                        final within = index % 11;
                        if (within == 0) {
                          return _Banner(
                            text: s.t('chapter', args: {'n': chapter + 1}),
                            theme: t,
                          );
                        }
                        final id = chapter * 10 + within;
                        if (id > repo.count) return const SizedBox.shrink();
                        final offset = _offsetFor(within);
                        final nextOffset = within < 10 && id < repo.count
                            ? _offsetFor(within + 1)
                            : null;
                        return _Node(
                          id: id,
                          stars: game.progress.bestStars(id),
                          unlocked: game.progress.isUnlocked(id),
                          current: id == game.currentLevel,
                          offsetX: offset,
                          nextOffsetX: nextOffset,
                          theme: t,
                          strings: s,
                          onTap: game.progress.isUnlocked(id)
                              ? () => _showPreview(id, t)
                              : null,
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.theme});
  final String text;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _LevelMapScreenState._banner,
      alignment: Alignment.center,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.shelfTop, theme.shelfFront, theme.shelfEdge],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.brass, width: 1.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 17,
          color: theme.gold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _Node extends StatefulWidget {
  const _Node({
    required this.id,
    required this.stars,
    required this.unlocked,
    required this.current,
    required this.offsetX,
    required this.nextOffsetX,
    required this.theme,
    required this.strings,
    required this.onTap,
  });

  final int id;
  final int stars;
  final bool unlocked;
  final bool current;
  final double offsetX;
  final double? nextOffsetX;
  final GameThemeData theme;
  final Strings strings;
  final VoidCallback? onTap;

  @override
  State<_Node> createState() => _NodeState();
}

class _NodeState extends State<_Node> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.current && !Motion.reduce) _pulse.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final orbColor = !widget.unlocked
        ? const Color(0xFF3E3B42)
        : (widget.current ? t.gold : t.accent);
    final label = widget.strings.t('level', args: {'n': widget.id});

    return SizedBox(
      height: _LevelMapScreenState._nodeRow,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.nextOffsetX != null)
            Positioned.fill(
              child: CustomPaint(
                painter: _TrailPainter(
                  fromX: widget.offsetX,
                  toX: widget.nextOffsetX!,
                  color: widget.unlocked
                      ? t.brass.withValues(alpha: 0.55)
                      : Colors.white.withValues(alpha: 0.14),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(widget.offsetX, 0),
            child: Semantics(
              button: widget.unlocked,
              label: widget.unlocked
                  ? '$label, ${widget.stars} stars'
                  : '$label, locked',
              child: GestureDetector(
                onTap: widget.onTap,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final glow =
                        widget.current ? 10 + 10 * _pulse.value : 0.0;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color.lerp(orbColor, Colors.white, 0.25)!,
                                orbColor,
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: widget.unlocked
                                  ? Colors.white.withValues(alpha: 0.72)
                                  : Colors.white24,
                              width: 2.2,
                            ),
                            boxShadow: [
                              const BoxShadow(
                                color: Color(0x66000000),
                                offset: Offset(0, 4),
                                blurRadius: 6,
                              ),
                              if (widget.current)
                                BoxShadow(
                                  color: t.gold.withValues(alpha: 0.65),
                                  blurRadius: glow,
                                  spreadRadius: glow / 3,
                                ),
                            ],
                          ),
                          child: widget.unlocked
                              ? Text(
                                  widget.strings.number(widget.id),
                                  style: TextStyle(
                                    color: widget.current
                                        ? Colors.black87
                                        : Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                  ),
                                )
                              : const Icon(Icons.lock_rounded,
                                  color: Colors.white54),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: i < widget.stars
                                    ? t.gold
                                    : Colors.transparent,
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  const _TrailPainter({
    required this.fromX,
    required this.toX,
    required this.color,
  });

  final double fromX;
  final double toX;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final start = Offset(cx + fromX, size.height * 0.44);
    final end = Offset(cx + toX, size.height * 1.44);
    final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(start.dx, mid.dy, mid.dx, mid.dy)
      ..quadraticBezierTo(end.dx, mid.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _TrailPainter oldDelegate) =>
      oldDelegate.fromX != fromX ||
      oldDelegate.toX != toX ||
      oldDelegate.color != color;
}
