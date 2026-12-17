import 'dart:ui';

import 'package:bullseye_arc/components/dart_component.dart';
import 'package:bullseye_arc/components/dart_skins.dart';
import 'package:bullseye_arc/components/obstacles.dart';
import 'package:bullseye_arc/components/sky_background.dart';
import 'package:bullseye_arc/components/target_component.dart';
import 'package:bullseye_arc/config/game_constants.dart';
import 'package:bullseye_arc/config/shop_items.dart';
import 'package:bullseye_arc/game/difficulty_manager.dart';
import 'package:bullseye_arc/game/theme_manager.dart';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Render & physics smoke tests', () {
    test('SkyBackground renders all 3 sky phases, wind, obstacles, and target', () {
      final rec = PictureRecorder();
      final canvas = Canvas(rec);

      for (final score in [0, 5, 10]) {
        final bg = SkyBackground();
        bg.update(2.0, score, wind: 150.0);
        bg.render(canvas, Vector2(400, 800), Vector2(300, -200), 0.4);
        bg.renderWind(canvas, Vector2(400, 800), 150.0);
      }

      final barrier = BarrierComponent(
        const BarrierSpec(
          x: 420,
          baseHeight: 220,
          amplitude: 80,
          speed: 1.6,
          phase: 0.4,
        ),
      );
      barrier.update(0.016);
      barrier.render(canvas);

      final ring = BonusRingComponent(
        const RingSpec(x: 300, height: 240),
      );
      ring.update(0.016);
      ring.render(canvas);
      ring.collect();
      ring.update(0.2);
      ring.render(canvas);

      final target = TargetComponent(
        config: const TargetConfig(
          targetX: 700,
          centerHeight: 220,
          wind: 80,
          moving: false,
          amplitude: 0,
          moveSpeed: 0,
          bullRatio: GC.bullRatioBase,
          powerSpeed: GC.oscillationSpeed,
        ),
      );
      target.render(canvas);

      final pic = rec.endRecording();
      pic.dispose();
    });

    test('ThemeManager cycles every 5 points and obeys theme overrides', () {
      expect(ThemeManager.phaseForClassicScore(0), 0);
      expect(ThemeManager.phaseForClassicScore(4), 0);
      expect(ThemeManager.phaseForClassicScore(5), 1);
      expect(ThemeManager.phaseForClassicScore(10), 2);
      expect(ThemeManager.phaseForClassicScore(15), 0);

      expect(
        ThemeManager.resolveTargetPhase(score: 3, mode: SkyThemeMode.day),
        0,
      );
      expect(
        ThemeManager.resolveTargetPhase(score: 3, mode: SkyThemeMode.night),
        2,
      );

      final bgAuto = SkyBackground();
      bgAuto.update(2.0, 10);
      expect(bgAuto.current.top, ThemeManager.phases[2].top);

      final bgDay = SkyBackground();
      bgDay.update(2.0, 10, mode: SkyThemeMode.day);
      expect(bgDay.current.top, ThemeManager.phases[0].top);
    });

    test('DartSkinPainter renders all 5 skins with and without fireMode', () {
      final rec = PictureRecorder();
      final canvas = Canvas(rec);

      for (final style in DartStyle.values) {
        for (final fire in [false, true]) {
          DartSkinPainter.paint(
            canvas,
            style,
            length: GC.dartLength,
            height: 16.0,
            fireMode: fire,
            time: 0.5,
          );
        }
      }

      final pic = rec.endRecording();
      pic.dispose();
    });

    test('DartComponent bounce falls to ground and rotates', () {
      final dart = DartComponent();
      dart.position.setValues(500, -200);
      final initialAngle = dart.angle;
      dart.startBounce(vx: -200, vyDown: -150, spin: 12);

      var hitGroundAt = -1.0;
      const dt = 1.0 / 60.0;
      for (var i = 0; i < 300; i++) {
        dart.update(dt);
        if (dart.position.y >= 0.0) {
          hitGroundAt = (i + 1) * dt;
          break;
        }
      }

      expect(hitGroundAt, greaterThan(0.0));
      expect(hitGroundAt, lessThanOrEqualTo(3.0));
      expect(dart.angle, isNot(closeTo(initialAngle, 1e-3)));
    });

    test('DartTrailComponent renders all 4 TrailStyles (cyan, flame, electric, rainbow)', () {
      final rec = PictureRecorder();
      final canvas = Canvas(rec);

      for (final style in TrailStyle.values) {
        final dart = DartComponent();
        final trail = DartTrailComponent(dart, trailStyle: style);
        dart.launch(v0: 1000, wind: 0);
        for (var i = 0; i < 10; i++) {
          dart.update(0.016);
          trail.update(0.016);
        }
        trail.render(canvas);
      }

      final pic = rec.endRecording();
      pic.dispose();
    });
  });
}
