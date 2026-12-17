import 'dart:math' as math;

import '../config/game_constants.dart';

/// Pure ballistic & power-oscillation math (no Flame imports).
class Ballistics {
  Ballistics._();

  static final double cosTheta = math.cos(GC.thetaRad);
  static final double sinTheta = math.sin(GC.thetaRad);

  /// Initial launch speed from normalized power in [0.0, 1.0].
  static double v0FromPower(double power) {
    final p = power.clamp(0.0, 1.0);
    return GC.vMin + p * (GC.vMax - GC.vMin);
  }

  /// Advances a ping-pong power value between 0.0 and 1.0.
  static ({double power, int dir}) pingPong(
    double power,
    int dir,
    double dt, {
    double speed = GC.oscillationSpeed,
  }) {
    if (dt <= 0) {
      return (power: power.clamp(0.0, 1.0), dir: dir >= 0 ? 1 : -1);
    }
    var p = power + dir * speed * dt;
    var d = dir >= 0 ? 1 : -1;

    while (p > 1.0 || p < 0.0) {
      if (p > 1.0) {
        p = 2.0 - p;
        d = -1;
      } else if (p < 0.0) {
        p = -p;
        d = 1;
      }
    }
    return (power: p.clamp(0.0, 1.0), dir: d);
  }

  /// Displacement from launch point at flight time [t].
  /// [dx] is rightward (+x); [dyUp] is upward (world y = -launchHeight - dyUp).
  static ({double dx, double dyUp}) offsetAt(
    double v0,
    double wind,
    double t,
  ) {
    final dx = v0 * cosTheta * t + 0.5 * wind * t * t;
    final dyUp = v0 * sinTheta * t - 0.5 * GC.gravity * t * t;
    return (dx: dx, dyUp: dyUp);
  }

  /// Velocity vector at flight time [t].
  /// [vx] is rightward; [vyUp] is upward.
  static ({double vx, double vyUp}) velocityAt(
    double v0,
    double wind,
    double t,
  ) {
    final vx = v0 * cosTheta + wind * t;
    final vyUp = v0 * sinTheta - GC.gravity * t;
    return (vx: vx, vyUp: vyUp);
  }

  /// Screen-space angle (radians, y-down) aligned with velocity vector.
  static double screenAngle(double vx, double vyUp) {
    return math.atan2(-vyUp, vx);
  }

  /// Earliest positive flight time [t] when horizontal displacement equals [dx].
  /// Returns null if unreachable (e.g. strong headwind turns the dart back).
  static double? timeToReachDx(double v0, double wind, double dx) {
    if (dx < 0) return null;
    final vx0 = v0 * cosTheta;
    if (dx == 0) return 0.0;
    if (wind.abs() < 1e-9) {
      return vx0 > 0 ? dx / vx0 : null;
    }
    final disc = vx0 * vx0 + 2.0 * wind * dx;
    if (disc < 0) return null;
    final sqrtDisc = math.sqrt(disc);
    final t1 = (-vx0 + sqrtDisc) / wind;
    final t2 = (-vx0 - sqrtDisc) / wind;

    double? best;
    if (t1 >= 0) best = t1;
    if (t2 >= 0 && (best == null || t2 < best)) {
      best = t2;
    }
    return best;
  }

  /// Height above ground (positive upward) when the dart crosses [dx].
  static double? crossingHeight(double v0, double wind, double dx) {
    final t = timeToReachDx(v0, wind, dx);
    if (t == null) return null;
    final offset = offsetAt(v0, wind, t);
    return GC.launchHeight + offset.dyUp;
  }

  /// Finds the power in [0.0, 1.0] whose trajectory crosses [dx] closest to [targetHeight].
  static double solvePowerForHeight(
    double dx,
    double wind,
    double targetHeight,
  ) {
    var bestPower = 0.5;
    var bestError = double.infinity;
    for (var step = 0; step <= 2000; step++) {
      final p = step * 0.0005;
      final v0 = v0FromPower(p);
      final h = crossingHeight(v0, wind, dx);
      if (h == null) continue;
      final err = (h - targetHeight).abs();
      if (err < bestError) {
        bestError = err;
        bestPower = p;
      }
    }
    return bestPower;
  }

  /// Samples [count] points along the ballistic curve evenly spaced by arc length
  /// from `worldLength / count` up to `worldLength`.
  static List<({double dx, double dyUp})> guidePoints(
    double v0,
    double wind,
    double worldLength,
    int count,
  ) {
    if (count <= 0 || worldLength <= 0) return const [];
    final points = <({double dx, double dyUp})>[];
    final stepLen = worldLength / count;

    var nextTarget = stepLen;
    var accLen = 0.0;
    var prevDx = 0.0;
    var prevDyUp = 0.0;

    const dt = 0.002;
    for (var t = dt; t <= 3.0 && points.length < count; t += dt) {
      final curr = offsetAt(v0, wind, t);
      final segDx = curr.dx - prevDx;
      final segDy = curr.dyUp - prevDyUp;
      final segLen = math.sqrt(segDx * segDx + segDy * segDy);
      if (segLen > 0) {
        while (accLen + segLen >= nextTarget && points.length < count) {
          final frac = ((nextTarget - accLen) / segLen).clamp(0.0, 1.0);
          points.add((
            dx: prevDx + segDx * frac,
            dyUp: prevDyUp + segDy * frac,
          ));
          nextTarget += stepLen;
        }
        accLen += segLen;
      }
      prevDx = curr.dx;
      prevDyUp = curr.dyUp;
    }

    return points;
  }
}
