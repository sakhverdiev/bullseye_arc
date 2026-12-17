import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../config/game_constants.dart';
import '../game/difficulty_manager.dart';

enum HitZone { bull, inner, outer, miss }

/// Oblique side-view dartboard with 3D rim depth, concentric rings, and lighting.
class TargetComponent extends PositionComponent {
  TargetComponent({required TargetConfig config})
    : _config = config,
      _baseHeight = config.centerHeight,
      super(
        position: Vector2(config.targetX, -config.centerHeight),
        size: Vector2(GC.boardThickness, GC.boardHeight),
        anchor: Anchor.center,
      );

  TargetConfig _config;
  double _baseHeight;
  double _phase = 0.0;

  // Transition interpolation
  bool _transitioning = false;
  double _transitionElapsed = 0.0;
  double _transitionDuration = GC.transitionDuration;
  double _startX = 0.0;
  double _startBaseHeight = 0.0;
  double _endX = 0.0;
  double _endBaseHeight = 0.0;

  TargetConfig get config => _config;
  double get faceX => position.x - GC.boardThickness / 2.0;
  double get centerY => position.y;
  double get currentHeight => -position.y;
  bool get isTransitioning => _transitioning;

  /// Classifies a hit given vertical offset [dy] from board center.
  static HitZone classify(double dy, double bullRatio) {
    final r = dy.abs() / GC.boardHalfHeight;
    if (r <= bullRatio) return HitZone.bull;
    if (r <= GC.innerRatio) return HitZone.inner;
    if (r <= GC.outerRatio) return HitZone.outer;
    return HitZone.miss;
  }

  /// Snaps immediately to a new configuration.
  void snapTo(TargetConfig config) {
    _config = config;
    _baseHeight = config.centerHeight;
    _phase = 0.0;
    _transitioning = false;
    position.setValues(config.targetX, -config.centerHeight);
  }

  /// Smoothly transitions to a new target configuration over [duration].
  void moveTo(
    TargetConfig config, {
    double duration = GC.transitionDuration,
  }) {
    _startX = position.x;
    _startBaseHeight = -position.y;
    _config = config;
    _endX = config.targetX;
    _endBaseHeight = config.centerHeight;
    _baseHeight = config.centerHeight;
    _phase = 0.0;
    _transitionElapsed = 0.0;
    _transitionDuration = duration;
    _transitioning = true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_transitioning) {
      _transitionElapsed += dt;
      final t = (_transitionElapsed / _transitionDuration).clamp(0.0, 1.0);
      final eased = _easeInOutCubic(t);
      final x = _startX + (_endX - _startX) * eased;
      final h = _startBaseHeight + (_endBaseHeight - _startBaseHeight) * eased;
      position.setValues(x, -h);
      if (t >= 1.0) {
        _transitioning = false;
        position.setValues(_endX, -_endBaseHeight);
      }
      return;
    }

    if (_config.moving) {
      _phase += _config.moveSpeed * dt;
      final h = _baseHeight + _config.amplitude * math.sin(_phase);
      position.y = -h;
    }
  }

  static double _easeInOutCubic(double t) {
    return t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;
  }

  @override
  void render(Canvas canvas) {
    final h = size.y;
    final halfH = h / 2.0;
    final ry = halfH;
    final rx = 0.17 * h;
    const depth = GC.boardDepth;

    // 1. Support pole and mounting bracket behind the board
    final groundLocalY = halfH + currentHeight;
    final bracketPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(depth + 4, halfH),
          width: 12,
          height: h * 0.28,
        ),
        const Radius.circular(3),
      ),
      bracketPaint,
    );
    final polePaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(depth + 4, h - 2),
      Offset(depth + 4, groundLocalY),
      polePaint,
    );

    // 2. Back ellipse (far side of the cylinder)
    final backRect = Rect.fromCenter(
      center: Offset(depth, halfH),
      width: rx * 2.0,
      height: ry * 2.0,
    );
    canvas.drawOval(backRect, Paint()..color = const Color(0xFF0B1220));

    // 3. Rim / side cylinder body connecting front (x = 0) and back (x = depth)
    final rimRect = Rect.fromLTRB(0, 0, depth, h);
    final rimPaint = Paint()
      ..shader = Gradient.linear(
        const Offset(0, 0),
        const Offset(depth, 0),
        const [Color(0xFF334155), Color(0xFF0F172A)],
      );
    canvas.drawRect(rimRect, rimPaint);

    // 4. Subtle neon glow behind front face
    final glowRect = Rect.fromCenter(
      center: Offset(0, halfH),
      width: (rx + 4.0) * 2.0,
      height: (ry + 4.0) * 2.0,
    );
    canvas.drawOval(
      glowRect,
      Paint()
        ..color = GC.bullColor.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // 5. Front face concentric ellipses
    Rect ellipseFor(double k) => Rect.fromCenter(
      center: Offset(0, halfH),
      width: rx * k * 2.0,
      height: ry * k * 2.0,
    );

    final frontRect = ellipseFor(1.0);
    // Outer zone (k = 1.0)
    canvas.drawOval(frontRect, Paint()..color = GC.outerRingColor);

    // Decorative double ring (k = 0.965)
    canvas.drawOval(
      ellipseFor(0.965),
      Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Inner zone (k = 0.60)
    final innerRect = ellipseFor(GC.innerRatio);
    canvas.drawOval(innerRect, Paint()..color = GC.innerRingColor);

    // Decorative treble ring at k = 0.60
    canvas.drawOval(
      innerRect,
      Paint()
        ..color = GC.bullColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Bullseye (k = bullRatio)
    canvas.drawOval(
      ellipseFor(_config.bullRatio),
      Paint()..color = GC.bullColor,
    );

    // Gold center dot
    canvas.drawCircle(
      Offset(0, halfH),
      2.5,
      Paint()..color = GC.goldColor,
    );

    // 6. 20 radial sector lines from bullRatio to 0.93
    final sectorPaint = Paint()
      ..color = const Color(0xFF000000).withValues(alpha: 0.25)
      ..strokeWidth = 1.0;
    for (var i = 0; i < 20; i++) {
      final a = i * 18.0 * math.pi / 180.0;
      final ca = math.cos(a);
      final sa = math.sin(a);
      canvas.drawLine(
        Offset(ca * rx * _config.bullRatio, halfH + sa * ry * _config.bullRatio),
        Offset(ca * rx * 0.93, halfH + sa * ry * 0.93),
        sectorPaint,
      );
    }

    // 7. 3D lighting sheen clipped to front ellipse
    canvas.save();
    final clipPath = Path()..addOval(frontRect);
    canvas.clipPath(clipPath);
    final sheenPaint = Paint()
      ..shader = Gradient.linear(
        Offset(-rx, halfH),
        Offset(rx, halfH),
        [
          const Color(0xFFFFFFFF).withValues(alpha: 0.18),
          const Color(0x00000000),
          const Color(0xFF000000).withValues(alpha: 0.25),
        ],
        const [0.0, 0.5, 1.0],
      );
    canvas.drawRect(frontRect, sheenPaint);
    canvas.restore();

    // 8. Crisp dark outline around front ellipse
    canvas.drawOval(
      frontRect,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }
}
