import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' show Colors;
import 'package:flutter/painting.dart';

import '../core/board.dart';
import '../core/level_session.dart';
import '../services/audio_service.dart';
import '../services/settings.dart';
import '../theme/game_theme.dart';
import '../theme/palette.dart';
import 'motion.dart';

/// Flame game that renders apothecary potion vials on carved shelves and
/// forwards player taps to [LevelSession].
class PotionGame extends FlameGame {
  PotionGame(
    this.session, {
    this.onTapResult,
    this.audio,
    this.settings,
  });

  final LevelSession session;

  /// Sound playback. Null in unit tests.
  final AudioService? audio;

  /// Optional settings driving theme shelf colors and accessibility overlays.
  final AppSettings? settings;

  /// Called after every tap with the outcome so the HUD can update.
  final void Function(TapResult result)? onTapResult;

  /// Active hint move highlighted directly on the board.
  Move? activeHint;

  late final BoardComponent boardView;

  /// Transparent canvas so [PotionBackdrop] renders behind the shelves.
  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    boardView = BoardComponent(this)..size = size;
    await add(boardView);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) boardView.size = size;
  }
}

class _Seg {
  _Seg(this.color, this.height);
  final int color;
  final double height;
}

class _Pour {
  _Pour(this.from, this.to, this.count, this.color);

  final int from;
  final int to;
  final int count;
  final int color;
  double t = 0;

  double get tiltEnd => Motion.secs(250);
  double get drainEnd => tiltEnd + Motion.secs(80) * count;
  double get returnEnd => drainEnd + Motion.secs(150);
  bool get done => t >= returnEnd;
}

class _Callout {
  String text = '';
  Color color = Colors.white;
  double x = 0;
  double y = 0;
  double life = 0;
  double maxLife = 0.9;
  bool alive = false;
}

/// Draws carved alchemist shelves, double-walled glass potion vials,
/// gravity-leveled pouring liquid, ice frost, corks, callouts, and confetti.
class BoardComponent extends PositionComponent with TapCallbacks {
  BoardComponent(this.game) : super(priority: 0);

  final PotionGame game;
  final math.Random _rng = math.Random(7);

  double _time = 0;

  // Invalid tap shake and red flash.
  int _shakeIndex = -1;
  double _shakeTime = 0;
  int _flashIndex = -1;
  double _flashTime = 0;
  static const double _shakeDuration = 0.3;
  static const double _flashDuration = 0.15;

  // Selection lift.
  int _liftedIndex = -1;
  double _liftTime = 0;
  static const double _liftPx = 15;

  // Pour, splash, ice thaw, solved-cork, and callouts.
  _Pour? _pour;
  bool _thawOnLanding = false;
  bool _solvedOnLanding = false;
  double _splashTime = -1;
  double _splashX = 0;
  double _splashY = 0;
  final List<Particle> _droplets =
      List<Particle>.generate(18, (_) => Particle());
  final List<Particle> _sparkles =
      List<Particle>.generate(24, (_) => Particle());
  final List<Particle> _confetti =
      List<Particle>.generate(140, (_) => Particle());
  final List<_Callout> _callouts =
      List<_Callout>.generate(4, (_) => _Callout());
  final Map<int, double> _corkAnim = <int, double>{};
  bool _celebrating = false;
  double _celebrateTime = 0;

  bool get busy => _pour != null;

  GameThemeData get _theme =>
      GameThemeData.byId(game.settings?.selectedTheme ?? 'potion_lab');

  bool get _colorBlind => game.settings?.colorBlindPatterns ?? false;
  bool get _highContrast => game.settings?.highContrast ?? false;

  void _flash(int index) {
    _shakeIndex = index;
    _shakeTime = 0;
    _flashIndex = index;
    _flashTime = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    final tubes = game.session.board.tubes;
    for (var i = 0; i < tubes.length; i++) {
      final isPourTarget = _pour != null && _pour!.to == i;
      final solved = !tubes[i].isEmpty && tubes[i].isSolved && !isPourTarget;
      if (solved) {
        final cur = _corkAnim[i] ?? 0.0;
        if (cur < 1.0) {
          _corkAnim[i] = clamp01(cur + dt / math.max(0.08, Motion.secs(240)));
        }
      } else {
        _corkAnim.remove(i);
      }
    }

    final sel = game.session.selected;
    if (sel != _liftedIndex) {
      _liftedIndex = sel;
      _liftTime = 0;
      if (sel != -1) game.audio?.playSfx(Sfx.lift);
    } else {
      _liftTime += dt;
    }

    if (_shakeIndex >= 0) {
      _shakeTime += dt;
      if (_shakeTime >= _shakeDuration) _shakeIndex = -1;
    }
    if (_flashIndex >= 0) {
      _flashTime += dt;
      if (_flashTime >= _flashDuration) _flashIndex = -1;
    }

    final pour = _pour;
    if (pour != null) {
      pour.t += dt;
      final dropletsFired = _splashTime >= 0;
      if (pour.t >= pour.drainEnd && !dropletsFired) {
        _startSplash(pour.to);
      }
      if (pour.done) {
        _pour = null;
      }
    }

    if (_splashTime >= 0) {
      _splashTime += dt;
      if (_splashTime > Motion.secs(360)) _splashTime = -1;
      _updateParticles(_droplets, dt, gravity: 880);
    }
    _updateParticles(_sparkles, dt, gravity: 180);

    for (final c in _callouts) {
      if (!c.alive) continue;
      c.life -= dt;
      c.y -= 28 * dt;
      if (c.life <= 0) c.alive = false;
    }

    final won = game.session.status == LevelStatus.won;
    if (!won) {
      _celebrating = false;
    } else if (!_celebrating && _pour == null) {
      _startCelebration();
    }
    if (_celebrating) {
      _celebrateTime += dt;
      if (!Motion.reduce) {
        _updateParticles(_confetti, dt, gravity: 480);
      }
    }
  }

  void _spawnCallout(String text, Color color, double x, double y) {
    if (Motion.reduce) return;
    for (final c in _callouts) {
      if (!c.alive) {
        c
          ..text = text
          ..color = color
          ..x = x
          ..y = y
          ..life = 0.95
          ..maxLife = 0.95
          ..alive = true;
        return;
      }
    }
  }

  void _startSplash(int target) {
    game.audio?.playSfx(Sfx.splash);
    if (_thawOnLanding) game.audio?.playSfx(Sfx.thawChime);
    final r = _tubeRectFor(target);
    final surface = _surfaceY(r, game.session.board.tubes[target].length);
    _splashX = r.center.dx;
    _splashY = surface;
    _splashTime = 0;
    final topColor = game.session.board.tubes[target].top;
    for (var i = 0; i < _droplets.length; i++) {
      final d = _droplets[i];
      final isIce = _thawOnLanding && i.isOdd;
      final angle = -math.pi / 2 + (_rng.nextDouble() - 0.5) * math.pi * 0.95;
      final speed = 165 + _rng.nextDouble() * 195;
      d
        ..x = _splashX
        ..y = isIce ? r.bottom - 16 : _splashY
        ..vx = math.cos(angle) * speed
        ..vy = math.sin(angle) * speed
        ..life = Motion.secs(340)
        ..maxLife = Motion.secs(340)
        ..color = isIce ? -1 : topColor
        ..alive = true;
    }
    if (_thawOnLanding) {
      _spawnCallout('Thawed!', const Color(0xFFA8F3FF), r.center.dx, r.top - 16);
    }
    if (_solvedOnLanding) {
      _burstSparkles(r.center.dx, r.top - 8);
      if (game.session.status != LevelStatus.won) {
        _spawnCallout('Sealed!', _theme.gold, r.center.dx, r.top - 28);
      }
    }
  }

  void _burstSparkles(double x, double y) {
    if (Motion.reduce) return;
    for (final s in _sparkles) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 60 + _rng.nextDouble() * 130;
      s
        ..x = x
        ..y = y
        ..vx = math.cos(angle) * speed
        ..vy = math.sin(angle) * speed - 60
        ..life = 0.65
        ..maxLife = 0.65
        ..color = _rng.nextInt(kUnitColors.length)
        ..alive = true;
    }
  }

  void _startCelebration() {
    _celebrating = true;
    _celebrateTime = 0;
    if (Motion.reduce) return;
    final w = size.x;
    for (final p in _confetti) {
      p
        ..x = _rng.nextDouble() * w
        ..y = -12 - _rng.nextDouble() * 80
        ..vx = (_rng.nextDouble() - 0.5) * 240
        ..vy = 90 + _rng.nextDouble() * 180
        ..angle = _rng.nextDouble() * math.pi
        ..spin = (_rng.nextDouble() - 0.5) * 11
        ..maxLife = 1.8
        ..life = 1.8
        ..color = _rng.nextInt(kUnitColors.length)
        ..alive = true;
    }
  }

  void _updateParticles(
    List<Particle> list,
    double dt, {
    required double gravity,
  }) {
    for (final p in list) {
      if (!p.alive) continue;
      p.life -= dt;
      if (p.life <= 0) {
        p.alive = false;
        continue;
      }
      p.vy += gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.angle += p.spin * dt;
    }
  }

  /// Layout of tube [i] of [n] tubes in a box of [area]. One row up to six
  /// tubes; two rows from seven.
  static Rect tubeRect(int i, int n, Vector2 area) {
    final perRow = n <= 6 ? n : (n + 1) ~/ 2;
    final rows = n <= 6 ? 1 : 2;
    final cellW = area.x / perRow;
    final cellH = area.y / rows;
    final row = i ~/ perRow;
    final col = i % perRow;
    final tubeW = math.min(cellW * 0.60, 62.0);
    final tubeH = math.min(cellH * 0.68, tubeW * 3.45);
    final cx = cellW * (col + 0.5);
    final cy = cellH * (row + 0.52);
    return Rect.fromCenter(center: Offset(cx, cy), width: tubeW, height: tubeH);
  }

  Rect _tubeRectFor(int i) => tubeRect(i, game.session.board.tubeCount, size);

  double _surfaceY(Rect rect, int units) {
    final pad = rect.width * 0.09;
    final innerBottom = rect.bottom - pad;
    final innerH = rect.height - 2 * pad;
    return innerBottom - innerH * units / game.session.board.capacity;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (busy) return;
    final p = event.localPosition;
    final n = game.session.board.tubeCount;
    for (var i = 0; i < n; i++) {
      final r = tubeRect(i, n, size);
      final hit =
          Rect.fromLTRB(r.left - 4, r.top - 22, r.right + 4, r.bottom + 10);
      if (hit.contains(Offset(p.x, p.y))) {
        tubeTapped(i);
        return;
      }
    }
    if (game.session.selected != -1) {
      final result = game.session.tap(game.session.selected);
      game.onTapResult?.call(result);
    }
  }

  void tubeTapped(int index) {
    final board = game.session.board;
    final targetFrozen =
        index >= 0 && index < board.tubeCount && board.tubes[index].frozen;
    final result = game.session.tap(index);
    if (result.outcome == TapOutcome.invalid) {
      _flash(index);
      game.audio?.playSfx(Sfx.bonk);
    }
    if (result.outcome == TapOutcome.poured) {
      final m = result.move!;
      final dstTube = game.session.board.tubes[m.to];
      final color = dstTube.top;
      _pour = _Pour(m.from, m.to, m.count, color);
      _thawOnLanding = targetFrozen;
      _solvedOnLanding = !dstTube.isEmpty && dstTube.isSolved;
      _splashTime = -1;
      game.audio?.playSfx(Sfx.pour, colorIndex: color);
    }
    game.onTapResult?.call(result);
  }

  @override
  void render(Canvas canvas) {
    final board = game.session.board;
    final n = board.tubeCount;
    final sel = game.session.selected;
    final hint = game.activeHint;

    // Carved wooden / stone shelves grounding each row of bottles.
    _drawShelves(canvas, n);

    if (hint != null && _pour == null) {
      _drawHintCue(canvas, hint, n);
    }

    for (var i = 0; i < n; i++) {
      final home = tubeRect(i, n, size);
      // Contact shadow stays on the shelf even when lifted or pouring.
      final shadowAlpha = (_pour != null && _pour!.from == i) ? 0.14 : 0.38;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(home.center.dx, home.bottom + 3),
          width: home.width * 0.85,
          height: 8,
        ),
        Paint()..color = Colors.black.withValues(alpha: shadowAlpha),
      );

      if (_pour != null && i == _pour!.from) continue;

      final rect = _restingRect(i, n, sel);
      final scale = _restingScale(i, sel);
      final pour = _pour;
      if (pour != null && i == pour.to) {
        _drawPouringTarget(canvas, rect, i, pour);
      } else {
        final solved = !board.tubes[i].isEmpty && board.tubes[i].isSolved;
        _drawTube(
          canvas,
          rect,
          board.tubes[i].units,
          frozen: board.tubes[i].frozen,
          solved: solved,
          flash: i == _flashIndex,
          selected: i == sel,
          scale: scale,
          tubeIndex: i,
          bubbles: true,
        );
      }
    }

    if (_pour != null) {
      final srcIdx = _pour!.from;
      final base = tubeRect(srcIdx, n, size);
      _drawPouringSource(canvas, base, srcIdx, _pour!);
    }

    _drawSplash(canvas);
    _drawSparkles(canvas);
    _drawCallouts(canvas);
    _drawConfetti(canvas);
  }

  void _drawShelves(Canvas canvas, int n) {
    final rows = n <= 6 ? 1 : 2;
    final perRow = n <= 6 ? n : (n + 1) ~/ 2;
    for (var r = 0; r < rows; r++) {
      final first = tubeRect(r * perRow, n, size);
      final shelfY = first.bottom + 1;
      final margin = math.max(12.0, size.x * 0.04);
      final shelfW = size.x - margin * 2;

      // Drop shadow under shelf.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(margin + 2, shelfY + 12, shelfW - 4, 10),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0x55000000),
      );

      // Brass support brackets on left & right.
      for (final bx in [margin + 18, margin + shelfW - 28]) {
        final bracket = RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, shelfY + 12, 10, 14),
          const Radius.circular(3),
        );
        canvas.drawRRect(bracket, Paint()..color = _theme.brass);
        canvas.drawCircle(
          Offset(bx + 5, shelfY + 21),
          1.8,
          Paint()..color = Colors.black45,
        );
      }

      // Main carved wooden / stone shelf plank.
      final plank = RRect.fromRectAndRadius(
        Rect.fromLTWH(margin, shelfY, shelfW, 14),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        plank,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_theme.shelfTop, _theme.shelfFront, _theme.shelfEdge],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(plank.outerRect),
      );

      // Subtle top bevel sheen.
      canvas.drawLine(
        Offset(margin + 6, shelfY + 1.5),
        Offset(margin + shelfW - 6, shelfY + 1.5),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..strokeWidth = 1.4,
      );
    }
  }

  Rect _restingRect(int i, int n, int sel) {
    var rect = tubeRect(i, n, size);
    if (i == sel) {
      final t = clamp01(_liftTime / Motion.secs(120));
      final e = easeOutBack(t);
      rect = rect.shift(Offset(0, -_liftPx * e));
      if (!Motion.reduce) {
        rect = rect.shift(Offset(0, 2.5 * math.sin(2 * math.pi * _time / 2.6)));
      }
    }
    if (i == _shakeIndex && _shakeTime < _shakeDuration) {
      final dx = 5 * math.sin(_shakeTime / _shakeDuration * 3 * 2 * math.pi);
      rect = rect.shift(Offset(dx, 0));
    }
    if (_celebrating && !Motion.reduce) {
      final local = (_celebrateTime - i * 0.06) / 0.34;
      if (local > 0 && local < 1) {
        rect = rect.shift(Offset(0, -14 * math.sin(math.pi * local)));
      }
    }
    return rect;
  }

  double _restingScale(int i, int sel) {
    if (i != sel) return 1.0;
    final t = clamp01(_liftTime / Motion.secs(120));
    return 1.0 + 0.06 * easeOutBack(t);
  }

  void _drawHintCue(Canvas canvas, Move hint, int n) {
    final pulse = Motion.reduce ? 0.8 : 0.55 + 0.45 * math.sin(_time * 6);
    final srcRect = tubeRect(hint.from, n, size);
    final dstRect = tubeRect(hint.to, n, size);
    final glowColor = _theme.gold.withValues(alpha: 0.48 + 0.38 * pulse);

    for (final r in [srcRect, dstRect]) {
      final halo = RRect.fromRectAndRadius(
        r.inflate(6),
        Radius.circular(r.width * 0.44),
      );
      canvas.drawRRect(
        halo,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..color = glowColor,
      );
    }

    final start = Offset(srcRect.center.dx, srcRect.top - 16);
    final end = Offset(dstRect.center.dx, dstRect.top - 16);
    final peak = Offset(
      (start.dx + end.dx) / 2,
      math.min(start.dy, end.dy) - 28 - (Motion.reduce ? 0 : 4 * pulse),
    );
    final arc = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(peak.dx, peak.dy, end.dx, end.dy);
    canvas.drawPath(
      arc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = _theme.gold.withValues(alpha: 0.92),
    );
    canvas.drawCircle(end, 5.5, Paint()..color = _theme.gold);
  }

  /// Glides the source bottle near the target lip, tilts while keeping liquid
  /// gravity-leveled inside, pours a glossy stream, and glides smoothly back.
  void _drawPouringSource(Canvas canvas, Rect homeRect, int index, _Pour pour) {
    final board = game.session.board;
    final src = board.tubes[pour.from];
    final dst = board.tubes[pour.to];
    final targetRect = tubeRect(pour.to, board.tubeCount, size);
    final side = targetRect.center.dx >= homeRect.center.dx ? 1.0 : -1.0;

    final pourPos = Offset(
      targetRect.center.dx - side * (targetRect.width * 0.85),
      targetRect.top - homeRect.height * 0.35,
    );

    final t = pour.t;
    double moveFactor;
    double tilt;
    if (t < pour.tiltEnd) {
      final p = easeInOut(clamp01(t / pour.tiltEnd));
      moveFactor = p;
      tilt = p;
    } else if (t < pour.drainEnd) {
      moveFactor = 1.0;
      tilt = 1.0;
    } else {
      final p = easeInOut(
        clamp01((t - pour.drainEnd) / (pour.returnEnd - pour.drainEnd)),
      );
      moveFactor = 1.0 - p;
      tilt = 1.0 - p;
    }

    final currentCenter =
        Offset.lerp(homeRect.center, pourPos, moveFactor)!;
    final rect = Rect.fromCenter(
      center: currentCenter,
      width: homeRect.width,
      height: homeRect.height,
    );

    final angle = side * tilt * 58 * math.pi / 180;
    final pivot = rect.topCenter;

    final drainSpan = pour.drainEnd - pour.tiltEnd;
    final drain =
        drainSpan <= 0 ? 1.0 : clamp01((t - pour.tiltEnd) / drainSpan);

    // Glossy tapered stream while draining.
    if (t >= pour.tiltEnd && t < pour.drainEnd) {
      final lipLocal = Offset(
        rect.center.dx + side * rect.width * 0.46,
        rect.top + 3,
      );
      final lip = _rotateAround(lipLocal, pivot, angle);
      final currentUnits = (dst.units.length - pour.count) + pour.count * drain;
      final surfaceY =
          _surfaceY(targetRect, currentUnits.floor()) -
              (currentUnits - currentUnits.floor()) *
                  (targetRect.height * 0.82 / board.capacity);
      final end = Offset(targetRect.center.dx, surfaceY);
      final control = Offset(
        lip.dx + (end.dx - lip.dx) * 0.45,
        lip.dy - 8,
      );
      final streamPath = Path()
        ..moveTo(lip.dx, lip.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
      final liquidColor = kUnitColors[pour.color % kUnitColors.length];
      canvas.drawPath(
        streamPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.5
          ..strokeCap = StrokeCap.round
          ..color = liquidColor.withValues(alpha: 0.35),
      );
      canvas.drawPath(
        streamPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.2
          ..strokeCap = StrokeCap.round
          ..color = liquidColor,
      );
      canvas.drawPath(
        streamPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.65),
      );
    }

    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);
    canvas.translate(-pivot.dx, -pivot.dy);

    final remaining = pour.count * (1 - drain);
    final segs = <_Seg>[
      for (final u in src.units) _Seg(u, 1),
      if (remaining > 0) _Seg(pour.color, remaining),
    ];
    _drawTubeSegments(
      canvas,
      rect,
      segs,
      frozen: src.frozen,
      solved: false,
      selected: false,
      index: index,
      gravityTilt: angle * 0.42,
    );
    canvas.restore();
  }

  void _drawPouringTarget(Canvas canvas, Rect rect, int index, _Pour pour) {
    final board = game.session.board;
    final dst = board.tubes[pour.to];
    final base = dst.units.length - pour.count;
    final drainSpan = pour.drainEnd - pour.tiltEnd;
    final drain =
        drainSpan <= 0 ? 1.0 : clamp01((pour.t - pour.tiltEnd) / drainSpan);
    final segs = <_Seg>[
      for (var k = 0; k < base; k++) _Seg(dst.units[k], 1),
      if (pour.count > 0 && pour.t >= pour.tiltEnd)
        _Seg(pour.color, pour.count * drain),
    ];
    _drawTubeSegments(
      canvas,
      rect,
      segs,
      frozen: dst.frozen,
      solved: false,
      selected: false,
      index: index,
      showBubbles: true,
      waveStrength:
          (pour.t >= pour.tiltEnd && pour.t < pour.drainEnd) ? 1.0 : 0.0,
    );
  }

  static Offset _rotateAround(Offset p, Offset pivot, double angle) {
    final dx = p.dx - pivot.dx;
    final dy = p.dy - pivot.dy;
    final c = math.cos(angle);
    final s = math.sin(angle);
    return Offset(pivot.dx + dx * c - dy * s, pivot.dy + dx * s + dy * c);
  }

  void _drawTube(
    Canvas canvas,
    Rect rect,
    List<int> units, {
    required bool frozen,
    required bool solved,
    required bool flash,
    required bool selected,
    required double scale,
    required int tubeIndex,
    required bool bubbles,
  }) {
    final segs = [for (final u in units) _Seg(u, 1)];
    if (scale != 1) {
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.scale(scale);
      canvas.translate(-rect.center.dx, -rect.center.dy);
    }
    _drawTubeSegments(
      canvas,
      rect,
      segs,
      frozen: frozen,
      solved: solved,
      selected: selected,
      index: tubeIndex,
      showBubbles: bubbles,
    );
    if (flash) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.42)),
        Paint()..color = const Color(0x77FF3B30),
      );
    }
    if (scale != 1) canvas.restore();
  }

  /// Glass vial with double-walled rim, clipped gradient liquid, slosh tilt,
  /// frost crystals, gold collar + cork seal, and glass reflection.
  void _drawTubeSegments(
    Canvas canvas,
    Rect rect,
    List<_Seg> segs, {
    required bool frozen,
    required bool solved,
    required bool selected,
    required int index,
    bool showBubbles = false,
    double waveStrength = 0.0,
    double gravityTilt = 0.0,
  }) {
    final cornerR = rect.width * 0.42;
    final outer = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(rect.width * 0.14),
      topRight: Radius.circular(rect.width * 0.14),
      bottomLeft: Radius.circular(cornerR),
      bottomRight: Radius.circular(cornerR),
    );

    if (solved || selected) {
      final glowColor = solved
          ? _theme.gold.withValues(alpha: 0.28)
          : _theme.accentSecondary.withValues(alpha: 0.34);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(5), Radius.circular(cornerR)),
        Paint()..color = glowColor,
      );
    }

    // Double-walled glass tint.
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            _theme.glassTint.withValues(alpha: 0.28),
            _theme.glassTint.withValues(alpha: 0.06),
            _theme.glassTint.withValues(alpha: 0.20),
          ],
        ).createShader(rect),
    );

    final pad = rect.width * 0.095;
    final innerRect = Rect.fromLTRB(
      rect.left + pad,
      rect.top + pad * 1.4,
      rect.right - pad,
      rect.bottom - pad,
    );
    final innerRRect = RRect.fromRectAndCorners(
      innerRect,
      topLeft: Radius.circular(rect.width * 0.08),
      topRight: Radius.circular(rect.width * 0.08),
      bottomLeft: Radius.circular(math.max(4, cornerR - pad)),
      bottomRight: Radius.circular(math.max(4, cornerR - pad)),
    );

    canvas.save();
    canvas.clipRRect(innerRRect);

    final unitH = innerRect.height / game.session.board.capacity;
    var fromBottom = 0.0;
    for (var s = 0; s < segs.length; s++) {
      final seg = segs[s];
      final baseColor = kUnitColors[seg.color % kUnitColors.length];
      final darker = Color.lerp(baseColor, const Color(0xFF000000), 0.24)!;
      final lighter = Color.lerp(baseColor, const Color(0xFFFFFFFF), 0.25)!;
      final h = seg.height * unitH;
      final top = innerRect.bottom - fromBottom * unitH - h;
      final cell = Rect.fromLTWH(innerRect.left, top, innerRect.width, h + 0.8);

      // Slosh top surface slant when the bottle tilts during pouring.
      final slant = s == segs.length - 1 ? math.tan(gravityTilt) * 10 : 0.0;
      final segPath = Path()
        ..moveTo(cell.left - 4, cell.top - slant)
        ..lineTo(cell.right + 4, cell.top + slant)
        ..lineTo(cell.right + 4, cell.bottom)
        ..lineTo(cell.left - 4, cell.bottom)
        ..close();

      canvas.drawPath(
        segPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lighter, baseColor, darker],
            stops: const [0.0, 0.35, 1.0],
          ).createShader(cell),
      );

      if (s == segs.length - 1) {
        final wobble = waveStrength > 0
            ? math.sin(_time * 28) * 2.5 * waveStrength
            : math.sin(_time * 3 + index) * 0.8;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(innerRect.center.dx, top + 1.5 + wobble * 0.3),
            width: innerRect.width * 0.94,
            height: 5.5,
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.38),
        );
      }

      if (_colorBlind && h >= 10) {
        _drawPatternSymbol(
            canvas, cell.center, seg.color, innerRect.width * 0.24);
      }

      if (s == 0 && frozen) {
        _drawIceOverlay(canvas, cell);
      }

      fromBottom += seg.height;
    }

    if (showBubbles && fromBottom > 0) {
      _drawBubbles(canvas, innerRect, index, fromBottom * unitH);
    }

    canvas.restore();

    // Inner glass thickness rim.
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.white.withValues(alpha: 0.16),
    );

    // Specular glass highlight streak on left side.
    final shineRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        rect.left + rect.width * 0.15,
        rect.top + rect.height * 0.10,
        rect.left + rect.width * 0.23,
        rect.bottom - rect.height * 0.12,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      shineRect,
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );

    // Outer glass edge.
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _highContrast ? 3.2 : (selected ? 2.8 : 2.1)
        ..color = selected
            ? Colors.white
            : (solved
                ? _theme.gold
                : (_highContrast ? Colors.white : _theme.glassRim)),
    );

    // Flared apothecary bottle lip.
    final lipRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(rect.center.dx, rect.top + 2),
        width: rect.width * 1.14,
        height: 8.5,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      lipRect,
      Paint()..color = _theme.glassTint.withValues(alpha: 0.38),
    );
    canvas.drawRRect(
      lipRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _highContrast ? 2.6 : 1.8
        ..color =
            selected ? Colors.white : (solved ? _theme.gold : _theme.glassRim),
    );

    // Gold neck ribbon & cork stopper when solved.
    if (solved) {
      final pop = easeOutBack(_corkAnim[index] ?? 1.0);
      final collar = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(rect.center.dx, rect.top + 9),
          width: rect.width * 0.96,
          height: 5,
        ),
        const Radius.circular(3),
      );
      canvas.drawRRect(collar, Paint()..color = _theme.gold);

      final corkW = rect.width * 0.54 * pop;
      final corkH = 12.0 * pop;
      final cork = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(rect.center.dx, rect.top - 4 * pop),
          width: corkW,
          height: corkH,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        cork,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE5B172), Color(0xFF9C5E2A)],
          ).createShader(cork.outerRect),
      );
      canvas.drawRRect(
        cork,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFFFE0A3),
      );
    }
  }

  void _drawIceOverlay(Canvas canvas, Rect cell) {
    canvas.drawRect(cell, Paint()..color = const Color(0x88CCF6FF));
    final facetPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(cell.left + 4, cell.bottom - 4),
      Offset(cell.center.dx, cell.top + 4),
      facetPaint,
    );
    canvas.drawLine(
      Offset(cell.center.dx, cell.bottom - 4),
      Offset(cell.right - 4, cell.top + 6),
      facetPaint,
    );
    final c = cell.center;
    const arm = 5.0;
    canvas.drawLine(
        Offset(c.dx - arm, c.dy), Offset(c.dx + arm, c.dy), facetPaint);
    canvas.drawLine(
        Offset(c.dx, c.dy - arm), Offset(c.dx, c.dy + arm), facetPaint);
  }

  void _drawPatternSymbol(Canvas canvas, Offset c, int colorIndex, double r) {
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.88);
    switch (colorIndex % 12) {
      case 0:
        canvas.drawCircle(c, r * 0.72, stroke);
      case 1:
        final p = Path()
          ..moveTo(c.dx, c.dy - r * 0.85)
          ..lineTo(c.dx + r * 0.85, c.dy)
          ..lineTo(c.dx, c.dy + r * 0.85)
          ..lineTo(c.dx - r * 0.85, c.dy)
          ..close();
        canvas.drawPath(p, stroke);
      case 2:
        final p = Path()
          ..moveTo(c.dx, c.dy - r * 0.85)
          ..lineTo(c.dx + r * 0.8, c.dy + r * 0.7)
          ..lineTo(c.dx - r * 0.8, c.dy + r * 0.7)
          ..close();
        canvas.drawPath(p, stroke);
      case 3:
        canvas.drawRect(
          Rect.fromCenter(center: c, width: r * 1.3, height: r * 1.3),
          stroke,
        );
      case 4:
        canvas.drawLine(
            Offset(c.dx - r * 0.8, c.dy), Offset(c.dx + r * 0.8, c.dy), stroke);
        canvas.drawLine(
            Offset(c.dx, c.dy - r * 0.8), Offset(c.dx, c.dy + r * 0.8), stroke);
      case 5:
        canvas.drawLine(Offset(c.dx - r * 0.7, c.dy - r * 0.7),
            Offset(c.dx + r * 0.7, c.dy + r * 0.7), stroke);
        canvas.drawLine(Offset(c.dx + r * 0.7, c.dy - r * 0.7),
            Offset(c.dx - r * 0.7, c.dy + r * 0.7), stroke);
      case 6:
        canvas.drawCircle(c, r * 0.45, fill);
      case 7:
        final p = Path()
          ..moveTo(c.dx - r * 0.8, c.dy - r * 0.7)
          ..lineTo(c.dx + r * 0.8, c.dy - r * 0.7)
          ..lineTo(c.dx, c.dy + r * 0.85)
          ..close();
        canvas.drawPath(p, stroke);
      case 8:
        canvas.drawLine(Offset(c.dx - r * 0.85, c.dy - r * 0.35),
            Offset(c.dx + r * 0.85, c.dy - r * 0.35), stroke);
        canvas.drawLine(Offset(c.dx - r * 0.85, c.dy + r * 0.35),
            Offset(c.dx + r * 0.85, c.dy + r * 0.35), stroke);
      case 9:
        canvas.drawCircle(c, r * 0.75, stroke);
        canvas.drawCircle(c, r * 0.25, fill);
      case 10:
        final p = Path()
          ..moveTo(c.dx, c.dy - r * 0.85)
          ..lineTo(c.dx + r * 0.85, c.dy)
          ..lineTo(c.dx, c.dy + r * 0.85)
          ..lineTo(c.dx - r * 0.85, c.dy)
          ..close();
        canvas.drawPath(p, fill);
      default:
        canvas.drawRect(
          Rect.fromCenter(center: c, width: r * 1.15, height: r * 1.15),
          fill,
        );
    }
  }

  void _drawBubbles(Canvas canvas, Rect inner, int index, double fillPx) {
    if (Motion.reduce) return;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.45);
    for (var b = 0; b < 6; b++) {
      final seed = (index * 31 + b * 17) % 100 / 100.0;
      final x = inner.left + inner.width * (0.2 + 0.6 * seed);
      final speed = 0.25 + 0.15 * ((b * 7 + index) % 5) / 5;
      final phase = (_time * speed + seed) % 1.0;
      final y = inner.bottom - phase * fillPx;
      canvas.drawCircle(Offset(x, y), 1.8 + (b % 2), paint);
    }
  }

  void _drawSplash(Canvas canvas) {
    if (_splashTime < 0) return;
    final t = clamp01(_splashTime / Motion.secs(340));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(_splashX, _splashY),
        width: 68 * t,
        height: 18 * t,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = Colors.white.withValues(alpha: 1 - t),
    );
    for (final d in _droplets) {
      if (!d.alive) continue;
      final color = d.color < 0
          ? const Color(0xFFBDF7FF)
          : kUnitColors[d.color % kUnitColors.length];
      canvas.drawCircle(
        Offset(d.x, d.y),
        d.color < 0 ? 3.8 : 3.2,
        Paint()..color = color,
      );
    }
  }

  void _drawSparkles(Canvas canvas) {
    if (Motion.reduce) return;
    for (final s in _sparkles) {
      if (!s.alive) continue;
      final alpha = clamp01(s.life / s.maxLife);
      canvas.drawCircle(
        Offset(s.x, s.y),
        3.5 * alpha,
        Paint()..color = _theme.gold.withValues(alpha: alpha),
      );
    }
  }

  void _drawCallouts(Canvas canvas) {
    for (final c in _callouts) {
      if (!c.alive) continue;
      final alpha = clamp01(c.life / c.maxLife);
      final tp = TextPainter(
        text: TextSpan(
          text: c.text,
          style: TextStyle(
            color: c.color.withValues(alpha: alpha),
            fontSize: 16,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: alpha * 0.7),
                offset: const Offset(0, 1.5),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.x - tp.width / 2, c.y));
    }
  }

  void _drawConfetti(Canvas canvas) {
    if (!_celebrating || Motion.reduce) return;
    for (final p in _confetti) {
      if (!p.alive) continue;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -2.5, 8, 5),
          const Radius.circular(1.5),
        ),
        Paint()..color = kUnitColors[p.color % kUnitColors.length],
      );
      canvas.restore();
    }
  }
}
