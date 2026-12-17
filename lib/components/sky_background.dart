import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;

import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/theme_manager.dart';

class _Building {
  const _Building({
    required this.x,
    required this.w,
    required this.h,
    required this.hasAntenna,
    required this.windows,
  });

  final double x;
  final double w;
  final double h;
  final bool hasAntenna;
  final List<({Offset offset, bool twinkles, int id})> windows;
}

class _Cloud {
  const _Cloud({
    required this.xFrac,
    required this.yFrac,
    required this.speed,
    required this.puffs,
  });

  final double xFrac;
  final double yFrac;
  final double speed;
  final List<({double dx, double dy, double r})> puffs;
}

/// 2-layer parallax mountain/city background with Day -> Sunset -> Night cycle,
/// sun/moon, twinkling stars, 4 drifting clouds, lit windows, and wind streaks.
class SkyBackground {
  final ThemeManager theme = ThemeManager();

  static const double _mountainTileWidth = 1600.0;
  static const double _cityTileWidth = 1400.0;

  double _time = 0.0;
  double _windOffset = 0.0;

  SkyPalette get current => theme.current;

  static final List<({double x, double y, double r, double a})> _stars =
      _generateStars();

  static final List<({double x, double h})> _mountainPeaks =
      _generateMountainPeaks();

  static final List<_Building> _buildings = _generateBuildings();

  static final List<_Cloud> _clouds = _generateClouds();

  static final List<
    ({double x, double y, double len, double speedFactor, double phase})
  >
  _windStreaks = _generateWindStreaks();

  static List<({double x, double y, double r, double a})> _generateStars() {
    final r = math.Random(42);
    return List.generate(
      34,
      (_) => (
        x: r.nextDouble(),
        y: r.nextDouble() * 0.62,
        r: 0.8 + r.nextDouble() * 1.4,
        a: 0.25 + r.nextDouble() * 0.55,
      ),
    );
  }

  static List<({double x, double h})> _generateMountainPeaks() {
    final r = math.Random(7);
    final peaks = <({double x, double h})>[];
    var x = 0.0;
    while (x < _mountainTileWidth) {
      final h = 90.0 + r.nextDouble() * 110.0;
      peaks.add((x: x, h: h));
      x += 80.0 + r.nextDouble() * 80.0;
    }
    return peaks;
  }

  static List<_Building> _generateBuildings() {
    final r = math.Random(11);
    final list = <_Building>[];
    var x = 0.0;
    var winId = 0;
    while (x < _cityTileWidth - 34.0) {
      final w = 30.0 + r.nextDouble() * 40.0;
      final h = 40.0 + r.nextDouble() * 100.0;
      final hasAntenna = r.nextDouble() < 0.25;

      final windows = <({Offset offset, bool twinkles, int id})>[];
      final cols = math.max(1, ((w - 10) / 10).floor());
      final rows = math.max(1, ((h - 14) / 14).floor());
      for (var row = 0; row < rows; row++) {
        for (var col = 0; col < cols; col++) {
          if (r.nextDouble() < 0.30) {
            final wx = 6.0 + col * 10.0;
            final wy = 8.0 + row * 14.0;
            if (wx + 2.0 < w - 4.0 && wy + 3.0 < h - 4.0) {
              windows.add((
                offset: Offset(wx, wy),
                twinkles: r.nextDouble() < 0.30,
                id: winId++,
              ));
            }
          }
        }
      }

      list.add(
        _Building(
          x: x,
          w: w,
          h: h,
          hasAntenna: hasAntenna,
          windows: windows,
        ),
      );
      x += w + 4.0 + r.nextDouble() * 12.0;
    }
    return list;
  }

  static List<_Cloud> _generateClouds() {
    final r = math.Random(23);
    return List.generate(4, (idx) {
      final puffCount = 3 + r.nextInt(2);
      final puffs = <({double dx, double dy, double r})>[];
      for (var i = 0; i < puffCount; i++) {
        puffs.add((
          dx: (i - (puffCount - 1) / 2.0) * 18.0 + (r.nextDouble() - 0.5) * 6.0,
          dy: (r.nextDouble() - 0.5) * 7.0,
          r: 14.0 + r.nextDouble() * 15.0,
        ));
      }
      return _Cloud(
        xFrac: (idx + r.nextDouble() * 0.6) / 4.0,
        yFrac: 0.08 + r.nextDouble() * 0.24,
        speed: 8.0 + r.nextDouble() * 10.0,
        puffs: puffs,
      );
    });
  }

  static List<
    ({double x, double y, double len, double speedFactor, double phase})
  >
  _generateWindStreaks() {
    final r = math.Random(137);
    return List.generate(
      18,
      (_) => (
        x: r.nextDouble(),
        y: 0.10 + r.nextDouble() * 0.68,
        len: 30.0 + r.nextDouble() * 40.0,
        speedFactor: 0.7 + r.nextDouble() * 0.6,
        phase: r.nextDouble() * math.pi * 2.0,
      ),
    );
  }

  void update(
    double dt,
    int score, {
    double wind = 0.0,
    SkyThemeMode mode = SkyThemeMode.auto,
    bool isTimeAttack = false,
    double timeAttackElapsed = 0.0,
  }) {
    theme.update(
      dt,
      score: score,
      mode: mode,
      isTimeAttack: isTimeAttack,
      timeAttackElapsed: timeAttackElapsed,
    );

    _time += dt;
    if (wind.abs() >= 1.0) {
      _windOffset += wind * 1.6 * dt;
    }
  }

  void render(Canvas canvas, Vector2 size, Vector2 camPos, double zoom) {
    if (size.x <= 0 || size.y <= 0) return;
    final pal = theme.current;

    // 1. Sky vertical gradient
    final bgRect = Rect.fromLTWH(0, 0, size.x, size.y);
    final bgPaint = Paint()
      ..shader = Gradient.linear(
        Offset.zero,
        Offset(0, size.y),
        [pal.top, pal.bottom],
      );
    canvas.drawRect(bgRect, bgPaint);

    // 2. Sun (day & sunset)
    if (pal.sunAlpha > 0.01) {
      final sunCenter = Offset(size.x * 0.78, size.y * pal.sunY);
      canvas.drawCircle(
        sunCenter,
        60.0,
        Paint()
          ..shader = Gradient.radial(
            sunCenter,
            60.0,
            [
              pal.sunColor.withValues(alpha: 0.55 * pal.sunAlpha),
              pal.sunColor.withValues(alpha: 0.0),
            ],
          ),
      );
      canvas.drawCircle(
        sunCenter,
        28.0,
        Paint()..color = pal.sunColor.withValues(alpha: pal.sunAlpha),
      );
    }

    // 3. Crescent Moon (night)
    if (pal.moonAlpha > 0.01) {
      final moonCenter = Offset(size.x * 0.22, size.y * 0.14);
      canvas.drawCircle(
        moonCenter,
        14.0,
        Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: pal.moonAlpha),
      );
      canvas.drawCircle(
        moonCenter + const Offset(5.5, -3.0),
        12.5,
        Paint()..color = pal.top.withValues(alpha: pal.moonAlpha),
      );
    }

    // 4. Twinkling stars (sunset & night)
    if (pal.starAlpha > 0.01) {
      for (var i = 0; i < _stars.length; i++) {
        final s = _stars[i];
        final twinkle = 0.75 + 0.25 * math.sin(_time * 2.0 + i);
        final a = (s.a * pal.starAlpha * twinkle).clamp(0.0, 1.0);
        canvas.drawCircle(
          Offset(s.x * size.x, s.y * size.y),
          s.r,
          Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: a),
        );
      }
    }

    // 5. Minimal drifting clouds
    if (pal.cloudAlpha > 0.01) {
      final cloudShift = -camPos.x * zoom * 0.05;
      final span = size.x + 240.0;
      final cloudPaint = Paint()
        ..color = pal.cloudColor.withValues(alpha: pal.cloudAlpha);
      for (final c in _clouds) {
        final rawX = c.xFrac * span + _time * c.speed + cloudShift;
        final cx = ((rawX % span) + span) % span - 120.0;
        final cy = c.yFrac * size.y;
        for (final p in c.puffs) {
          canvas.drawCircle(Offset(cx + p.dx, cy + p.dy), p.r, cloudPaint);
        }
      }
    }

    final groundScreenY = (0.0 - camPos.y) * zoom + size.y / 2.0;
    final farBaseline =
        size.y * 0.80 + (groundScreenY - size.y * 0.82) * 0.15;
    final nearBaseline =
        size.y * 0.82 + (groundScreenY - size.y * 0.82) * 0.35;

    // 6. Far layer: geometric mountains (0.15x parallax)
    final farShift = -camPos.x * zoom * 0.15;
    _renderMountains(canvas, size, farBaseline, farShift, pal);

    // 7. Near layer: city silhouette (0.35x parallax)
    final nearShift = -camPos.x * zoom * 0.35;
    _renderCity(canvas, size, nearBaseline, nearShift, pal);
  }

  void _renderMountains(
    Canvas canvas,
    Vector2 size,
    double baseline,
    double shift,
    SkyPalette pal,
  ) {
    const tileW = _mountainTileWidth;
    final startOffset = ((shift % tileW) + tileW) % tileW - tileW;
    final fillPaint = Paint()..color = pal.far;
    final ridgeColor =
        Color.lerp(pal.far, const Color(0xFFFFFFFF), 0.08) ?? pal.far;
    final ridgePaint = Paint()
      ..color = ridgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var ox = startOffset; ox < size.x; ox += tileW) {
      final path = Path();
      final ridge = Path();
      final first = _mountainPeaks.first;
      path.moveTo(ox, size.y);
      path.lineTo(ox + first.x, baseline - first.h);
      ridge.moveTo(ox + first.x, baseline - first.h);

      for (var i = 1; i < _mountainPeaks.length; i++) {
        final p = _mountainPeaks[i];
        path.lineTo(ox + p.x, baseline - p.h);
        ridge.lineTo(ox + p.x, baseline - p.h);
      }

      path.lineTo(ox + tileW, baseline - first.h);
      ridge.lineTo(ox + tileW, baseline - first.h);
      path.lineTo(ox + tileW, size.y);
      path.close();

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(ridge, ridgePaint);
    }
  }

  void _renderCity(
    Canvas canvas,
    Vector2 size,
    double baseline,
    double shift,
    SkyPalette pal,
  ) {
    const tileW = _cityTileWidth;
    final startOffset = ((shift % tileW) + tileW) % tileW - tileW;
    final bodyPaint = Paint()..color = pal.near;
    final antennaPaint = Paint()
      ..color = pal.near
      ..strokeWidth = 1.5;
    final drawWindows = pal.windowAlpha >= 0.02;

    for (var ox = startOffset; ox < size.x; ox += tileW) {
      for (final b in _buildings) {
        final bx = ox + b.x;
        if (bx + b.w < 0 || bx > size.x) continue;
        final top = baseline - b.h;
        canvas.drawRect(
          Rect.fromLTRB(bx, top, bx + b.w, size.y),
          bodyPaint,
        );
        if (b.hasAntenna) {
          final ax = bx + b.w * 0.5;
          canvas.drawLine(Offset(ax, top), Offset(ax, top - 16.0), antennaPaint);
        }
        if (drawWindows) {
          for (final w in b.windows) {
            final twinkle = w.twinkles
                ? 0.7 + 0.3 * math.sin(_time * 1.5 + w.id)
                : 1.0;
            final alpha = (pal.windowAlpha * twinkle).clamp(0.0, 1.0);
            canvas.drawRect(
              Rect.fromLTWH(bx + w.offset.dx, top + w.offset.dy, 2.2, 3.2),
              Paint()..color = pal.window.withValues(alpha: alpha),
            );
          }
        }
      }
    }
  }

  /// Renders translucent gradient wind streaks tinted for the current sky phase.
  void renderWind(Canvas canvas, Vector2 size, double wind) {
    if (wind.abs() < 1.0 || size.x <= 0 || size.y <= 0) return;

    final strength = (wind.abs() / GC.maxWind).clamp(0.0, 1.0);
    final alpha = 0.08 + 0.24 * strength;
    final lenScale = 0.7 + 0.6 * strength;
    final baseColor = theme.current.windColor;

    for (final st in _windStreaks) {
      final len = st.len * lenScale;
      final span = size.x + len + 24.0;
      final rawX = st.x * span + _windOffset * st.speedFactor;
      final x = ((rawX % span) + span) % span - len;
      final y = st.y * size.y + math.sin(_time * 2.2 + st.phase) * 6.0;

      final paint = Paint()
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..shader = Gradient.linear(
          Offset(x, y),
          Offset(x + len, y),
          [
            baseColor.withValues(alpha: 0.0),
            baseColor.withValues(alpha: alpha),
            baseColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.5, 1.0],
        );
      canvas.drawLine(Offset(x, y), Offset(x + len, y), paint);
    }
  }
}
