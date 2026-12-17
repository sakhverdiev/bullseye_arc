import 'package:bullseye_arc/config/shop_items.dart';
import 'package:bullseye_arc/services/cosmetics_store.dart';
import 'package:bullseye_arc/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CosmeticsStore & StorageService', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'gold': 200});
      await StorageService.init();
    });

    test('defaults and v1.0 purchasing/equipping flow persist correctly', () async {
      expect(CosmeticsStore.ownedDarts(), {DartStyle.classicNeon});
      expect(CosmeticsStore.selectedDart(), DartStyle.classicNeon);
      expect(CosmeticsStore.ownedTrails(), {TrailStyle.cyan});
      expect(CosmeticsStore.selectedTrail(), TrailStyle.cyan);
      expect(StorageService.themeMode, SkyThemeMode.auto);

      // Buy Ninja Kunai (100 gold) -> 100 left
      expect(await CosmeticsStore.buyDart(DartStyle.ninjaKunai), isTrue);
      expect(StorageService.gold, 100);
      expect(CosmeticsStore.ownedDarts(), contains(DartStyle.ninjaKunai));

      // Cannot afford Laser Spear (250 gold) or Paper Plane (400 gold)
      expect(await CosmeticsStore.buyDart(DartStyle.laserSpear), isFalse);
      expect(await CosmeticsStore.buyDart(DartStyle.paperPlane), isFalse);
      expect(StorageService.gold, 100);

      // Equip checks
      expect(await CosmeticsStore.selectDart(DartStyle.laserSpear), isFalse);
      expect(await CosmeticsStore.selectDart(DartStyle.ninjaKunai), isTrue);
      expect(CosmeticsStore.selectedDart(), DartStyle.ninjaKunai);

      // Cannot afford Flame trail (150 gold) with 100 gold
      expect(await CosmeticsStore.buyTrail(TrailStyle.flame), isFalse);

      // With 180 gold, Flame trail purchase succeeds -> 30 left
      SharedPreferences.setMockInitialValues({'gold': 180});
      await StorageService.init();
      expect(await CosmeticsStore.buyTrail(TrailStyle.flame), isTrue);
      expect(StorageService.gold, 30);

      // Theme mode persists
      await StorageService.setThemeMode(SkyThemeMode.night);
      expect(StorageService.themeMode, SkyThemeMode.night);
    });
  });
}
