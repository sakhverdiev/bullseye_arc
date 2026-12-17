import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../config/game_constants.dart';
import '../game/difficulty_manager.dart';
import 'particle_effects.dart';

/// Vertically oscillating neon shield barrier with Fire Mode shatter support.
class BarrierComponent extends PositionComponent {
  BarrierComponent(this.spec)
    : _phase = spec.phase,
      super(
        position: Vector2(
          spec.x,
          -(spec.baseHeight + spec.amplitude * math.sin(spec.phase)),
        ),
        size: Vector2(GC.barrierWidth, GC.barrierHeight),
        anchor: Anchor.center,
      );

  final BarrierSpec spec;
  double _phase;
  double _fadeElapsed = 0.0;
  static const double _fadeDuration = 0.4;

  double get frontX => position.x - size.x / 2.0;
  double get centerY => position.y;
  double get halfH => size.y / 2.0;

  /// Shatters the barrier with neon-gold shards & sparks when pierced in Fire Mode.
  void shatter(World world, Vector2 hitPos) {
    spawnBarrierShatter(world, hitPos);
    spawnSparks(world, hitPos);
    removeFromParent();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _fadeElapsed = math.min(_fadeElapsed + dt, _fadeDuration);
    _phase += spec.speed * dt;
    final h = spec.baseHeight + spec.amplitude * math.sin(_phase);
    position.setValues(spec.x, -h);
  }

  @override
  void render(Canvas canvas) {
    final alpha = (_fadeElapsed / _fadeDuration).clamp(0.0, 1.0);
    if (alpha <= 0.01) return;

    final w = size.x;
    final h = size.y;
    final cx = w / 2.0;
    final cy = h / 2.0;

    // Faint dashed vertical guide rail covering full motion range
    final currentH = -position.y;
    final railTopLocalY =
        cy - (spec.baseHeight + spec.amplitude + h / 2.0 - currentH);
    final railBotLocalY =
        cy - (spec.baseHeight - spec.amplitude - h / 2.0 - currentH);
    final railPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.12 * alpha)
      ..strokeWidth = 1.5;
    for (var y = railTopLocalY; y < railBotLocalY; y += 10.0) {
      final yEnd = math.min(y + 5.0, railBotLocalY);
      canvas.drawLine(Offset(cx, y), Offset(cx, yEnd), railPaint);
    }

    final bodyRect = Rect.fromLTWH(0, 0, w, h);
    final bodyRRect = RRect.fromRectAndRadius(bodyRect, const Radius.circular(5));

    // Outer neon violet glow
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..color = GC.barrierColor.withValues(alpha: 0.35 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Main shield body
    canvas.drawRRect(
      bodyRRect,
      Paint()..color = GC.barrierColor.withValues(alpha: 0.85 * alpha),
    );

    // 3 diagonal hazard stripes clipped to body
    canvas.save();
    canvas.clipRRect(bodyRRect);
    final stripePaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.25 * alpha)
      ..strokeWidth = 4.0;
    for (var i = 0; i < 3; i++) {
      final sy = h * (0.24 + i * 0.26);
      canvas.drawLine(Offset(-4, sy + 10), Offset(w + 4, sy - 10), stripePaint);
    }
    canvas.restore();

    // Bright end caps
    final capPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9 * alpha)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(2, 2), Offset(w - 2, 2), capPaint);
    canvas.drawLine(Offset(2, h - 2), Offset(w - 2, h - 2), capPaint);
  }
}
