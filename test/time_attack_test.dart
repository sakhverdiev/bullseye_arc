import 'package:bullseye_arc/config/shop_items.dart';
import 'package:bullseye_arc/game/theme_manager.dart';
import 'package:bullseye_arc/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Time Attack mode storage & sky cycle', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await StorageService.init();
    });

    test('Classic and Time Attack best scores are persisted independently', () async {
      expect(StorageService.bestScoreFor(GameMode.classic), 0);
      expect(StorageService.bestScoreFor(GameMode.timeAttack), 0);

      await StorageService.saveBestFor(GameMode.classic, 42);
      await StorageService.saveBestFor(GameMode.timeAttack, 27);

      expect(StorageService.bestScoreFor(GameMode.classic), 42);
      expect(StorageService.bestScoreFor(GameMode.timeAttack), 27);

      // Lower scores do not overwrite existing bests
      await StorageService.saveBestFor(GameMode.classic, 15);
      await StorageService.saveBestFor(GameMode.timeAttack, 10);

      expect(StorageService.bestScoreFor(GameMode.classic), 42);
      expect(StorageService.bestScoreFor(GameMode.timeAttack), 27);
    });

    test('ThemeManager cycles every 20 seconds in Time Attack auto mode', () {
      expect(
        ThemeManager.resolveTargetPhase(
          score: 0,
          mode: SkyThemeMode.auto,
          isTimeAttack: true,
          timeAttackElapsed: 0.0,
        ),
        0, // Day
      );
      expect(
        ThemeManager.resolveTargetPhase(
          score: 12,
          mode: SkyThemeMode.auto,
          isTimeAttack: true,
          timeAttackElapsed: 19.9,
        ),
        0, // Still Day before 20s
      );
      expect(
        ThemeManager.resolveTargetPhase(
          score: 0,
          mode: SkyThemeMode.auto,
          isTimeAttack: true,
          timeAttackElapsed: 20.0,
        ),
        1, // Sunset
      );
      expect(
        ThemeManager.resolveTargetPhase(
          score: 0,
          mode: SkyThemeMode.auto,
          isTimeAttack: true,
          timeAttackElapsed: 40.0,
        ),
        2, // Night
      );
      expect(
        ThemeManager.resolveTargetPhase(
          score: 0,
          mode: SkyThemeMode.auto,
          isTimeAttack: true,
          timeAttackElapsed: 60.0,
        ),
        0, // Cycles back to Day
      );
    });
  });
}
