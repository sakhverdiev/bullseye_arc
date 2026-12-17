import 'package:bullseye_arc/config/game_constants.dart';
import 'package:bullseye_arc/game/dart_game.dart';
import 'package:bullseye_arc/game/difficulty_manager.dart';
import 'package:bullseye_arc/services/storage_service.dart';
import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Responsive camera & UX preferences', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await StorageService.init();
    });

    test('sound, haptic, and tutorial preferences persist cleanly', () async {
      expect(StorageService.soundMuted, isFalse);
      expect(StorageService.hapticEnabled, isTrue);
      expect(StorageService.tutorialCompleted, isFalse);

      await StorageService.setSoundMuted(true);
      await StorageService.setHapticEnabled(false);
      await StorageService.setTutorialCompleted(true);

      expect(StorageService.soundMuted, isTrue);
      expect(StorageService.hapticEnabled, isFalse);
      expect(StorageService.tutorialCompleted, isTrue);
    });

    test('computeAimCamera frames launcher and farthest target on 9:16 and desktop', () {
      const farConfig = TargetConfig(
        targetX: GC.maxTargetX,
        centerHeight: 360.0,
        wind: -120.0,
        moving: true,
        amplitude: 80.0,
        moveSpeed: 1.5,
        bullRatio: GC.bullRatioHard,
        powerSpeed: 1.5,
      );

      final viewports = [
        Vector2(390, 844), // 9:16 modern phone
        Vector2(360, 640), // compact portrait phone
        Vector2(800, 800), // square
        Vector2(1280, 800), // desktop/web landscape
      ];

      for (final vp in viewports) {
        final cam = DartGame.computeAimCamera(
          viewportSize: vp,
          cfg: farConfig,
          obstacleTop: 420.0,
        );
        expect(cam.zoom, greaterThan(0.15));

        final launchScreenX =
            (GC.launchX - cam.center.x) * cam.zoom + vp.x / 2.0;
        final targetScreenX =
            (farConfig.targetX - cam.center.x) * cam.zoom + vp.x / 2.0;
        final targetScreenY =
            (-farConfig.centerHeight - cam.center.y) * cam.zoom + vp.y / 2.0;

        // Launch point has room for the curved 46px power arc without clamping
        expect(launchScreenX, greaterThanOrEqualTo(50.0));
        expect(launchScreenX, lessThan(vp.x * 0.5));

        // Target is cleanly visible inside the viewport
        expect(targetScreenX, greaterThan(vp.x * 0.5));
        expect(targetScreenX, lessThan(vp.x));
        expect(targetScreenY, greaterThan(0.0));
        expect(targetScreenY, lessThan(vp.y));
      }
    });
  });
}
