import 'dart:math' as math;

import '../config/game_constants.dart';
import 'ballistics.dart';

/// Configuration for a single shot's target, wind, and power bar speed.
class TargetConfig {
  const TargetConfig({
    required this.targetX,
    required this.centerHeight,
    required this.wind,
    required this.moving,
    required this.amplitude,
    required this.moveSpeed,
    required this.bullRatio,
    required this.powerSpeed,
  });

  final double targetX;
  final double centerHeight;
  final double wind;
  final bool moving;
  final double amplitude;
  final double moveSpeed; // rad/s
  final double bullRatio;
  final double powerSpeed;

  double get faceX => targetX - GC.boardThickness / 2.0;
}

/// Specification for a vertically oscillating neon shield barrier.
class BarrierSpec {
  const BarrierSpec({
    required this.x,
    required this.baseHeight,
    required this.amplitude,
    required this.speed,
    required this.phase,
  });

  final double x;
  final double baseHeight;
  final double amplitude;
  final double speed;
  final double phase;
}

/// Specification for a floating golden bonus ring along the ideal trajectory.
class RingSpec {
  const RingSpec({required this.x, required this.height});

  final double x;
  final double height;
}

/// Combined obstacle plan for a single throw.
class ObstaclePlan {
  const ObstaclePlan({this.barrier, this.ring});

  static const ObstaclePlan none = ObstaclePlan();

  final BarrierSpec? barrier;
  final RingSpec? ring;
}

/// Computes progressive target distance, height, wind, motion, and power speed.
class DifficultyManager {
  const DifficultyManager();

  /// Ping-pong oscillation speed scales up smoothly starting at shot 10.
  static double powerSpeedFor(int shotIndex) {
    if (shotIndex < 10) return GC.oscillationSpeed;
    return math.min(
      GC.oscillationSpeed + 0.05 * (shotIndex - 9),
      GC.maxOscillationSpeed,
    );
  }

  TargetConfig configFor(int shotIndex, math.Random rng) {
    final powerSpeed = powerSpeedFor(shotIndex);

    if (shotIndex < 5) {
      // Phase 1 (0–4): distance only, fixed height, no wind, static board.
      final targetX =
          GC.minTargetX + rng.nextDouble() * (GC.maxTargetXEarly - GC.minTargetX);
      return TargetConfig(
        targetX: targetX,
        centerHeight: 200.0,
        wind: 0.0,
        moving: false,
        amplitude: 0.0,
        moveSpeed: 0.0,
        bullRatio: GC.bullRatioBase,
        powerSpeed: powerSpeed,
      );
    }

    final targetX =
        GC.minTargetX + rng.nextDouble() * (GC.maxTargetX - GC.minTargetX);
    var centerHeight = 140.0 + rng.nextDouble() * (440.0 - 140.0);

    // Wind scales up steadily from shot 5 and ramps faster from shot 10+.
    final rawBaseWind =
        40.0 + 10.0 * (shotIndex - 5) + (shotIndex >= 10 ? 8.0 * (shotIndex - 10) : 0.0);
    final baseWindMag = rawBaseWind.clamp(0.0, GC.maxWind);
    final windMag = (baseWindMag * (0.6 + rng.nextDouble() * 0.4)).clamp(
      0.0,
      GC.maxWind,
    );
    final wind = (rng.nextBool() ? 1.0 : -1.0) * windMag;

    final bool moving;
    final double amplitude;
    final double moveSpeed;
    final double bullRatio;

    if (shotIndex < 10) {
      // Phase 2a (5–9): variable height + wind, static board.
      moving = false;
      amplitude = 0.0;
      moveSpeed = 0.0;
      bullRatio = GC.bullRatioBase;
    } else if (shotIndex < 15) {
      // Phase 2b (10–14): gentle vertical motion + stronger wind & faster bar.
      moving = true;
      amplitude = 25.0 + rng.nextDouble() * (40.0 - 25.0);
      moveSpeed = 0.9 + rng.nextDouble() * (1.3 - 0.9);
      bullRatio = GC.bullRatioBase;
    } else {
      // Phase 3 (15+): stronger ramping motion + 15% narrower bullseye.
      moving = true;
      amplitude = math.min(
        55.0 + rng.nextDouble() * (90.0 - 55.0) + 3.0 * (shotIndex - 15),
        120.0,
      );
      moveSpeed = math.min(
        1.3 + rng.nextDouble() * (1.9 - 1.3) + 0.03 * (shotIndex - 15),
        2.6,
      );
      bullRatio = GC.bullRatioHard;
    }

    // Clamp height so board clears the ground and remains physically reachable.
    final dx = targetX - GC.boardThickness / 2.0 - GC.launchX;
    final maxReachable = Ballistics.crossingHeight(GC.vMax, wind, dx) ?? 440.0;
    final minCenter = amplitude + GC.boardHalfHeight + GC.minGroundClearance;
    final maxCenter = math.min(440.0, maxReachable - amplitude - 5.0);
    centerHeight = centerHeight.clamp(minCenter, math.max(minCenter, maxCenter));

    return TargetConfig(
      targetX: targetX,
      centerHeight: centerHeight,
      wind: wind,
      moving: moving,
      amplitude: amplitude,
      moveSpeed: moveSpeed,
      bullRatio: bullRatio,
      powerSpeed: powerSpeed,
    );
  }

  /// Plans interactive obstacles (moving barrier and/or bonus ring) for score >= 6.
  ObstaclePlan planObstacles({
    required int score,
    required TargetConfig cfg,
    required math.Random rng,
  }) {
    if (score < GC.obstacleMinScore) return ObstaclePlan.none;

    final span = cfg.faceX - GC.launchX;
    final solvedPower = Ballistics.solvePowerForHeight(
      span,
      cfg.wind,
      cfg.centerHeight,
    );
    final v0 = Ballistics.v0FromPower(solvedPower);

    double? trajH(double x) =>
        Ballistics.crossingHeight(v0, cfg.wind, x - GC.launchX);

    BarrierSpec? barrier;
    final barrierChance = math.min(
      0.35 + 0.01 * (score - GC.obstacleMinScore),
      0.55,
    );
    if (rng.nextDouble() < barrierChance) {
      final bx = GC.launchX + span * (0.45 + rng.nextDouble() * 0.25);
      final amp = 70.0 + rng.nextDouble() * 40.0; // 70..110
      final speed = 1.4 + rng.nextDouble() * 0.8; // 1.4..2.2
      final phase = rng.nextDouble() * math.pi * 2.0;
      var base = trajH(bx) ?? cfg.centerHeight;
      final minBase = amp + GC.barrierHeight / 2.0 + 10.0;
      if (base < minBase) {
        base = minBase;
      }
      barrier = BarrierSpec(
        x: bx,
        baseHeight: base,
        amplitude: amp,
        speed: speed,
        phase: phase,
      );
    }

    RingSpec? ring;
    if (rng.nextDouble() < 0.30) {
      double? rx;
      final candidate = GC.launchX + span * (0.30 + rng.nextDouble() * 0.40);
      if (barrier == null || (candidate - barrier.x).abs() >= 120.0) {
        rx = candidate;
      } else {
        for (var attempt = 0; attempt < 10; attempt++) {
          final reroll = GC.launchX + span * (0.25 + rng.nextDouble() * 0.50);
          if ((reroll - barrier.x).abs() >= 120.0) {
            rx = reroll;
            break;
          }
        }
      }
      if (rx != null) {
        final rh = trajH(rx);
        if (rh != null && rh >= 40.0) {
          ring = RingSpec(x: rx, height: rh);
        }
      }
    }

    return ObstaclePlan(barrier: barrier, ring: ring);
  }
}
