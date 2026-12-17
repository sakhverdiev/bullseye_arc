import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../config/game_constants.dart';
import '../game/difficulty_manager.dart';

export 'barrier_component.dart';

/// Floating golden bonus ring that rewards +10 gold if passed through before hitting the board.
class BonusRingComponent extends PositionComponent {
  BonusRingComponent(this.spec)
    : super(
        position: Vector2(spec.x, -spec.height),
        size: Vector2(GC.ringRx * 2.0, GC.ringRy * 2.0),
        anchor: Anchor.center,
      );

  final RingSpec spec;
  double _time = 0.0;
  bool _collected = false;
  double _collectElapsed = 0.0;
  static const double _collectDuration = 0.35;

  bool get collected => _collected;
  double get centerY => position.y;

  void collect() {
    if (_collected) return;
    _collected = true;
    _collectElapsed = 0.0;
  }

  void resetCollected() {
    _collected = false;
    _collectElapsed = 0.0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (_collected) {
      _collectElapsed = math.min(_collectElapsed + dt, _collectDuration);
      return;
    }
    final bob = 10.0 * math.sin(2.0 * _time);
    position.setValues(spec.x, -(spec.height + bob));
  }

  @override
  void render(Canvas canvas) {
    if (_collected && _collectElapsed >= _collectDuration) {
      return;
    }

    final progress = _collected
        ? (_collectElapsed / _collectDuration).clamp(0.0, 1.0)
        : 0.0;
    final scaleFactor = 1.0 + 0.6 * progress;
    final alpha = (1.0 - progress).clamp(0.0, 1.0);

    final cx = size.x / 2.0;
    final cy = size.y / 2.0;
    final rx = GC.ringRx * scaleFactor;
    final ry = GC.ringRy * scaleFactor;
    final oval = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2.0,
      height: ry * 2.0,
    );

    // Outer gold glow
    canvas.drawOval(
      oval,
      Paint()
        ..color = GC.goldColor.withValues(alpha: 0.5 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Main gold ring stroke
    canvas.drawOval(
      oval,
      Paint()
        ..color = GC.goldColor.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0,
    );

    // Inner bright highlight stroke
    final innerOval = Rect.fromCenter(
      center: Offset(cx, cy),
      width: (rx - 1.5).clamp(1.0, double.infinity) * 2.0,
      height: (ry - 1.5).clamp(1.0, double.infinity) * 2.0,
    );
    canvas.drawOval(
      innerOval,
      Paint()
        ..color = const Color(0xFFFEF08A).withValues(alpha: 0.85 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Rotating sparkle dot on the rim
    if (!_collected) {
      final a = _time * 3.2;
      final sx = cx + math.cos(a) * rx;
      final sy = cy + math.sin(a) * ry;
      canvas.drawCircle(
        Offset(sx, sy),
        2.6,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.95),
      );
    }
  }
}
