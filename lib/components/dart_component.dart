import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show HSVColor;

import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/ballistics.dart';
import '../game/dart_game.dart';
import 'dart_skins.dart';
import 'target_component.dart';

enum DartState { idle, flying, bouncing, stuckBoard, stuckGround }

/// Procedural dart with analytic projectile flight, bounce physics, and skins.
class DartComponent extends PositionComponent {
  DartComponent({
    this.fireMode = false,
    this.style = DartStyle.classicNeon,
  }) : super(
         position: Vector2(GC.launchX, -GC.launchHeight),
         size: Vector2(GC.dartLength, 16),
         anchor: Anchor.centerRight,
       ) {
    angle = -GC.thetaRad;
    prevPosition = position.clone();
  }

  DartState dartState = DartState.idle;
  bool fireMode;
  DartStyle style;

  double flightTime = 0.0;
  double launchV0 = GC.vMin;
  double windAccel = 0.0;
  Vector2 prevPosition = Vector2.zero();

  TargetComponent? _attachedTarget;
  Vector2 _attachedOffset = Vector2.zero();
  double _stuckBaseAngle = 0.0;
  double _wobbleElapsed = 0.0;
  double _time = 0.0;

  Vector2 bounceVel = Vector2.zero();
  double angVel = 0.0;

  void launch({required double v0, required double wind}) {
    launchV0 = v0;
    windAccel = wind;
    flightTime = 0.0;
    dartState = DartState.flying;
    prevPosition.setFrom(position);
  }

  void startBounce({
    required double vx,
    required double vyDown,
    required double spin,
  }) {
    dartState = DartState.bouncing;
    bounceVel.setValues(vx, vyDown);
    angVel = spin;
    prevPosition.setFrom(position);
  }

  void stickToBoard({
    required TargetComponent target,
    required Vector2 worldTip,
  }) {
    dartState = DartState.stuckBoard;
    position.setFrom(worldTip);
    _attachedTarget = target;
    _attachedOffset = worldTip - target.position;
    _stuckBaseAngle = angle;
    _wobbleElapsed = 0.0;
  }

  void stickToGround(Vector2 worldTip) {
    dartState = DartState.stuckGround;
    position.setFrom(worldTip);
  }

  /// World position of the dart tail (for ribbon & fire trail emission).
  Vector2 get tailPosition {
    return Vector2(
      position.x - math.cos(angle) * GC.dartLength * 0.85,
      position.y - math.sin(angle) * GC.dartLength * 0.85,
    );
  }

  ({double vx, double vyUp}) get currentVelocity =>
      Ballistics.velocityAt(launchV0, windAccel, flightTime);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    switch (dartState) {
      case DartState.idle:
        break;
      case DartState.flying:
        prevPosition.setFrom(position);
        flightTime += dt;
        final offset = Ballistics.offsetAt(launchV0, windAccel, flightTime);
        position.setValues(
          GC.launchX + offset.dx,
          -(GC.launchHeight + offset.dyUp),
        );
        final vel = Ballistics.velocityAt(launchV0, windAccel, flightTime);
        angle = Ballistics.screenAngle(vel.vx, vel.vyUp);
        break;
      case DartState.bouncing:
        prevPosition.setFrom(position);
        flightTime += dt;
        bounceVel.y += GC.gravity * dt;
        position.addScaled(bounceVel, dt);
        angle += angVel * dt;
        break;
      case DartState.stuckBoard:
        final t = _attachedTarget;
        if (t != null) {
          position.setFrom(t.position + _attachedOffset);
        }
        if (_wobbleElapsed < GC.wobbleDuration) {
          _wobbleElapsed += dt;
          final tau = _wobbleElapsed.clamp(0.0, GC.wobbleDuration);
          angle =
              _stuckBaseAngle +
              0.25 * math.exp(-8.0 * tau) * math.sin(40.0 * tau);
        } else {
          angle = _stuckBaseAngle;
        }
        break;
      case DartState.stuckGround:
        break;
    }
  }

  @override
  void render(Canvas canvas) {
    DartSkinPainter.paint(
      canvas,
      style,
      length: size.x,
      height: size.y,
      fireMode: fireMode,
      time: _time,
    );
  }
}

/// Permanent short 6-dot aim guide at the dart tip that reacts to power.
class TrajectoryHintComponent extends Component
    with HasGameReference<DartGame> {
  @override
  void render(Canvas canvas) {
    final st = game.state;
    if (st != GameState.aiming && st != GameState.charging) return;

    final zoom = game.camera.viewfinder.zoom.clamp(0.1, 5.0);
    final power = st == GameState.charging ? game.power : 0.0;
    final lengthPx = 55.0 + 55.0 * power;
    final worldLen = lengthPx / zoom;
    final startGap = 10.0 / zoom;

    final v0 = Ballistics.v0FromPower(power);
    final wind = game.target.config.wind;
    const dotCount = 6;
    final pts = Ballistics.guidePoints(v0, wind, worldLen, dotCount);

    final Color dotColor;
    if (game.fireMode.value) {
      dotColor = GC.goldColor;
    } else if (game.trailStyle.value.isRainbow) {
      dotColor = GC.dartColor;
    } else {
      dotColor = game.trailStyle.value.color;
    }

    final originX = GC.launchX + Ballistics.cosTheta * startGap;
    final originY = -(GC.launchHeight + Ballistics.sinTheta * startGap);

    for (var i = 0; i < pts.length; i++) {
      final frac = (i + 1) / dotCount;
      final p = pts[i];
      final x = originX + p.dx;
      final y = originY - p.dyUp;
      final radiusPx = 3.2 - 1.6 * frac;
      final worldRadius = radiusPx / zoom;
      final alpha = (0.85 * (1.0 - frac) + 0.12).clamp(0.12, 0.95);
      canvas.drawCircle(
        Offset(x, y),
        worldRadius,
        Paint()..color = dotColor.withValues(alpha: alpha),
      );
    }
  }
}

/// Tapered glowing neon ribbon trail behind the dart during flight and bounce.
class DartTrailComponent extends Component {
  DartTrailComponent(
    this.dart, {
    this.trailStyle = TrailStyle.cyan,
  }) : super(priority: -1);

  final DartComponent dart;
  final TrailStyle trailStyle;

  static const double _maxAge = 0.28;
  static const double _minSpacingSq = 9.0; // 3 world units squared

  final List<({Vector2 pos, double age})> _points = [];
  double _time = 0.0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];
      _points[i] = (pos: p.pos, age: p.age + dt);
    }
    _points.removeWhere((p) => p.age >= _maxAge);

    if (dart.dartState == DartState.flying ||
        dart.dartState == DartState.bouncing) {
      final tail = dart.tailPosition;
      if (_points.isEmpty ||
          _points.last.pos.distanceToSquared(tail) >= _minSpacingSq) {
        _points.add((pos: tail, age: 0.0));
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (_points.length < 2) return;

    for (var i = 1; i < _points.length; i++) {
      final prev = _points[i - 1];
      final curr = _points[i];
      final t = (1.0 - curr.age / _maxAge).clamp(0.0, 1.0);
      if (t <= 0.01) continue;

      final p0 = Offset(prev.pos.x, prev.pos.y);
      final p1 = Offset(curr.pos.x, curr.pos.y);
      final coreAlpha = 0.75 * t;

      if (!dart.fireMode && trailStyle == TrailStyle.flame) {
        final flameColor = t > 0.5
            ? (Color.lerp(
                    const Color(0xFFF97316),
                    const Color(0xFFFACC15),
                    (t - 0.5) * 2.0,
                  ) ??
                  const Color(0xFFF97316))
            : (Color.lerp(
                    const Color(0xFFEF4444),
                    const Color(0xFFF97316),
                    t * 2.0,
                  ) ??
                  const Color(0xFFEF4444));
        final flutter = 0.85 + 0.30 * math.sin(_time * 28.0 + i * 1.7);
        final coreWidth = (0.8 + 4.8 * t) * flutter;

        canvas.drawLine(
          p0,
          p1,
          Paint()
            ..color = flameColor.withValues(alpha: 0.45 * coreAlpha)
            ..strokeWidth = coreWidth * 2.3
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawLine(
          p0,
          p1,
          Paint()
            ..color = flameColor.withValues(alpha: coreAlpha)
            ..strokeWidth = coreWidth
            ..strokeCap = StrokeCap.round,
        );
        if (i.isEven) {
          canvas.drawCircle(
            p1 + Offset(0, -4.0 * (1.0 - t)),
            1.8 * t,
            Paint()
              ..color = const Color(0xFFFDE047).withValues(alpha: 0.7 * t),
          );
        }
        continue;
      }

      if (!dart.fireMode && trailStyle == TrailStyle.electric) {
        final dx = p1.dx - p0.dx;
        final dy = p1.dy - p0.dy;
        final len = math.sqrt(dx * dx + dy * dy);
        final perpX = len > 0.01 ? -dy / len : 0.0;
        final perpY = len > 0.01 ? dx / len : 1.0;
        final jitter = math.sin(_time * 45.0 + i * 3.7) * 5.0 * t;
        final mid = Offset(
          (p0.dx + p1.dx) * 0.5 + perpX * jitter,
          (p0.dy + p1.dy) * 0.5 + perpY * jitter,
        );

        canvas.drawLine(
          p0,
          p1,
          Paint()
            ..color = const Color(0xFFA855F7).withValues(alpha: 0.35 * coreAlpha)
            ..strokeWidth = (1.6 + 4.0 * t) * 2.0
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        final boltPaint = Paint()
          ..color = (i.isEven ? const Color(0xFF38BDF8) : const Color(0xFFE0F2FE))
              .withValues(alpha: (0.85 * t).clamp(0.0, 1.0))
          ..strokeWidth = 0.8 + 1.8 * t
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p0, mid, boltPaint);
        canvas.drawLine(mid, p1, boltPaint);
        continue;
      }

      final Color segColor;
      if (dart.fireMode) {
        segColor = GC.goldColor;
      } else if (trailStyle.isRainbow) {
        final hue = (i * 25.0 + _time * 120.0) % 360.0;
        segColor = HSVColor.fromAHSV(1.0, hue, 0.8, 1.0).toColor();
      } else {
        segColor = trailStyle.color;
      }

      final coreWidth = 0.6 + 4.4 * t;

      // Glow pass
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = segColor.withValues(alpha: 0.35 * coreAlpha)
          ..strokeWidth = coreWidth * 2.2
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      // Core pass
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = segColor.withValues(alpha: coreAlpha)
          ..strokeWidth = coreWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }
}
