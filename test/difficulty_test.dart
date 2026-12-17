import 'dart:math' as math;

import 'package:bullseye_arc/config/game_constants.dart';
import 'package:bullseye_arc/game/ballistics.dart';
import 'package:bullseye_arc/game/difficulty_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const manager = DifficultyManager();

  group('DifficultyManager progression', () {
    test('shots < 5 have zero wind and static target', () {
      final rng = math.Random(1);
      for (var shot = 0; shot < 5; shot++) {
        final cfg = manager.configFor(shot, rng);
        expect(cfg.wind, 0.0);
        expect(cfg.moving, isFalse);
        expect(cfg.bullRatio, GC.bullRatioBase);
      }
    });

    test('shots 5..9 have static target and standard bullRatio', () {
      final rng = math.Random(2);
      for (var shot = 5; shot < 10; shot++) {
        final cfg = manager.configFor(shot, rng);
        expect(cfg.moving, isFalse);
        expect(cfg.bullRatio, GC.bullRatioBase);
        expect(cfg.wind.abs(), lessThanOrEqualTo(GC.maxWind));
      }
    });

    test('shots 10..14 have gentle movement and standard bullRatio', () {
      final rng = math.Random(22);
      for (var shot = 10; shot < 15; shot++) {
        final cfg = manager.configFor(shot, rng);
        expect(cfg.moving, isTrue);
        expect(cfg.amplitude, inInclusiveRange(25.0, 40.0));
        expect(cfg.moveSpeed, inInclusiveRange(0.9, 1.3));
        expect(cfg.bullRatio, GC.bullRatioBase);
        expect(cfg.wind.abs(), lessThanOrEqualTo(GC.maxWind));
      }
    });

    test('shots >= 15 have stronger movement and narrowed bullRatio (0.1275)', () {
      final rng = math.Random(3);
      for (var shot = 15; shot < 30; shot++) {
        final cfg = manager.configFor(shot, rng);
        expect(cfg.moving, isTrue);
        expect(cfg.bullRatio, closeTo(0.1275, 1e-9));
        expect(cfg.amplitude, inInclusiveRange(55.0, 120.0));
        expect(cfg.moveSpeed, inInclusiveRange(1.3, 2.6));
        expect(cfg.wind.abs(), lessThanOrEqualTo(GC.maxWind));
      }
    });

    test('powerSpeedFor ramps from shot 10 and caps at 2.0', () {
      for (var shot = 0; shot < 10; shot++) {
        expect(DifficultyManager.powerSpeedFor(shot), closeTo(1.2, 1e-9));
      }
      expect(DifficultyManager.powerSpeedFor(10), closeTo(1.25, 1e-9));
      expect(DifficultyManager.powerSpeedFor(25), closeTo(2.0, 1e-9));
      expect(DifficultyManager.powerSpeedFor(40), closeTo(2.0, 1e-9));

      var prev = DifficultyManager.powerSpeedFor(0);
      for (var shot = 1; shot <= 40; shot++) {
        final curr = DifficultyManager.powerSpeedFor(shot);
        expect(curr, greaterThanOrEqualTo(prev));
        prev = curr;
      }
    });

    test('distances respect +50% min/max ranges across seeds', () {
      for (var seed = 0; seed < 30; seed++) {
        final rng = math.Random(seed);
        for (var shot = 0; shot <= 30; shot++) {
          final cfg = manager.configFor(shot, rng);
          if (shot < 5) {
            expect(cfg.targetX, inInclusiveRange(570.0, 975.0));
          } else {
            expect(cfg.targetX, inInclusiveRange(570.0, 1140.0));
          }
        }
      }
    });

    test('board bottom clearance is always >= 20', () {
      for (var seed = 0; seed < 50; seed++) {
        final rng = math.Random(seed);
        for (var shot = 0; shot <= 30; shot++) {
          final cfg = manager.configFor(shot, rng);
          final minBottom =
              cfg.centerHeight - cfg.amplitude - GC.boardHalfHeight;
          expect(
            minBottom,
            greaterThanOrEqualTo(GC.minGroundClearance - 1e-9),
            reason: 'seed=$seed shot=$shot minBottom=$minBottom',
          );
        }
      }
    });

    test('reachability: every generated target bullseye is reachable', () {
      bool canHitBull(TargetConfig cfg, double targetCenterH) {
        final dx = cfg.faceX - GC.launchX;
        final bullTol = cfg.bullRatio * GC.boardHalfHeight;
        for (var step = 0; step <= 2000; step++) {
          final p = step * 0.0005;
          final v0 = Ballistics.v0FromPower(p);
          final h = Ballistics.crossingHeight(v0, cfg.wind, dx);
          if (h != null && (h - targetCenterH).abs() <= bullTol) {
            return true;
          }
        }
        return false;
      }

      for (var seed = 0; seed < 50; seed++) {
        final rng = math.Random(seed);
        for (var shot = 0; shot <= 30; shot++) {
          final cfg = manager.configFor(shot, rng);
          expect(
            canHitBull(cfg, cfg.centerHeight),
            isTrue,
            reason:
                'Base center unreachable: seed=$seed shot=$shot '
                'x=${cfg.targetX} h=${cfg.centerHeight} wind=${cfg.wind}',
          );
          if (cfg.moving) {
            expect(
              canHitBull(cfg, cfg.centerHeight + cfg.amplitude),
              isTrue,
              reason:
                  'Top amplitude unreachable: seed=$seed shot=$shot '
                  'x=${cfg.targetX} h=${cfg.centerHeight + cfg.amplitude} '
                  'wind=${cfg.wind}',
            );
            expect(
              canHitBull(cfg, cfg.centerHeight - cfg.amplitude),
              isTrue,
              reason:
                  'Bottom amplitude unreachable: seed=$seed shot=$shot '
                  'x=${cfg.targetX} h=${cfg.centerHeight - cfg.amplitude} '
                  'wind=${cfg.wind}',
            );
          }
        }
      }
    });
  });
}
