import 'dart:math' as math;

import 'package:bullseye_arc/config/game_constants.dart';
import 'package:bullseye_arc/game/ballistics.dart';
import 'package:bullseye_arc/game/difficulty_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const manager = DifficultyManager();

  group('Obstacle planning', () {
    test('score < 6 produces no obstacles', () {
      for (var seed = 0; seed < 50; seed++) {
        final rng = math.Random(seed);
        for (var score = 0; score < GC.obstacleMinScore; score++) {
          final cfg = manager.configFor(score, rng);
          final plan = manager.planObstacles(
            score: score,
            cfg: cfg,
            rng: rng,
          );
          expect(plan.barrier, isNull);
          expect(plan.ring, isNull);
        }
      }
    });

    test('obstacles for score 6..40 satisfy geometry, clearance, and spacing', () {
      var barrierCount = 0;
      var ringCount = 0;

      for (var seed = 0; seed < 200; seed++) {
        final rng = math.Random(seed);
        for (var score = 6; score <= 40; score++) {
          final cfg = manager.configFor(score, rng);
          final plan = manager.planObstacles(
            score: score,
            cfg: cfg,
            rng: rng,
          );
          final span = cfg.faceX - GC.launchX;
          final solvedPower = Ballistics.solvePowerForHeight(
            span,
            cfg.wind,
            cfg.centerHeight,
          );
          final v0 = Ballistics.v0FromPower(solvedPower);

          final b = plan.barrier;
          if (b != null) {
            barrierCount++;
            expect(b.x, greaterThan(GC.launchX + 0.44 * span));
            expect(b.x, lessThan(GC.launchX + 0.71 * span));
            expect(b.amplitude, inInclusiveRange(70.0, 110.0));
            expect(
              b.baseHeight - b.amplitude - GC.barrierHeight / 2.0,
              greaterThanOrEqualTo(10.0 - 1e-9),
            );
            expect(b.amplitude, greaterThan(GC.barrierHeight / 2.0 + 20.0));
          }

          final r = plan.ring;
          if (r != null) {
            ringCount++;
            expect(
              r.x,
              inInclusiveRange(
                GC.launchX + 0.25 * span - 1e-9,
                GC.launchX + 0.75 * span + 1e-9,
              ),
            );
            final expectedH = Ballistics.crossingHeight(
              v0,
              cfg.wind,
              r.x - GC.launchX,
            );
            expect(expectedH, isNotNull);
            expect((r.height - expectedH!).abs(), lessThan(1.0));
            expect(r.height, greaterThanOrEqualTo(40.0));
          }

          if (b != null && r != null) {
            expect((r.x - b.x).abs(), greaterThanOrEqualTo(120.0 - 1e-9));
          }
        }
      }

      expect(barrierCount, greaterThan(0));
      expect(ringCount, greaterThan(0));
    });

    test('solvePowerForHeight hits within bullseye tolerance', () {
      final rng = math.Random(99);
      for (final shot in [0, 7, 12, 20, 30]) {
        final cfg = manager.configFor(shot, rng);
        final dx = cfg.faceX - GC.launchX;
        final p = Ballistics.solvePowerForHeight(dx, cfg.wind, cfg.centerHeight);
        final v0 = Ballistics.v0FromPower(p);
        final h = Ballistics.crossingHeight(v0, cfg.wind, dx);
        expect(h, isNotNull);
        expect(
          (h! - cfg.centerHeight).abs(),
          lessThanOrEqualTo(cfg.bullRatio * GC.boardHalfHeight),
        );
      }
    });
  });
}
