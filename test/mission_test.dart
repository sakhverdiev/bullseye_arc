import 'package:bullseye_arc/components/target_component.dart';
import 'package:bullseye_arc/config/game_constants.dart';
import 'package:bullseye_arc/config/shop_items.dart';
import 'package:bullseye_arc/game/mission_manager.dart';
import 'package:bullseye_arc/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('MissionManager', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'gold': 100});
      await StorageService.init();
    });

    test('loads 3 distinct active missions and persists across reloads', () {
      final m = MissionManager()..load();
      expect(m.active.length, 3);
      expect(m.active.map((e) => e.type).toSet().length, 3);

      final m2 = MissionManager()..load();
      expect(
        m2.active.map((e) => e.type).toList(),
        m.active.map((e) => e.type).toList(),
      );
    });

    test('completing a mission awards +50 gold, emits banner, and rotates slot', () {
      final m = MissionManager()..load();
      // Initial 3 missions: ringsInRun (target 2), windyBullseye (1), hitStreak5 (5)
      expect(m.active[0].type, MissionType.ringsInRun);

      expect(m.onRingPassed(), isEmpty);
      expect(m.active[0].progress, 1);

      final events = m.onRingPassed();
      expect(events.length, 1);
      expect(events.first.reward, GC.missionRewardGold);
      expect(StorageService.gold, 150);

      // Replaced with a new distinct mission
      expect(m.active.length, 3);
      expect(m.active.map((e) => e.type).toSet().length, 3);
      expect(m.active[0].type, isNot(MissionType.ringsInRun));
    });

    test('hitStreak5 resets on miss and windyBullseye requires wind > 1.0', () {
      final m = MissionManager()..load();

      // Hit in light wind (15 / 30 = 0.5 <= 1.0) -> does NOT trigger windyBullseye
      final lightEvents = m.onBoardHit(
        zone: HitZone.bull,
        windAccel: 15.0,
        combo: 1,
        runScore: 3,
        mode: GameMode.classic,
      );
      expect(lightEvents, isEmpty);
      expect(
        m.active.firstWhere((e) => e.type == MissionType.hitStreak5).progress,
        1,
      );

      // Miss resets hitStreak5
      m.onMiss();
      expect(
        m.active.firstWhere((e) => e.type == MissionType.hitStreak5).progress,
        0,
      );

      // Bullseye in strong wind (45 / 30 = 1.5 > 1.0) -> completes windyBullseye!
      final windyEvents = m.onBoardHit(
        zone: HitZone.bull,
        windAccel: -45.0,
        combo: 1,
        runScore: 3,
        mode: GameMode.classic,
      );
      expect(windyEvents.length, 1);
      expect(windyEvents.first.title, MissionType.windyBullseye.title);
      expect(StorageService.gold, 150);
    });

    test('timeAttack20 completes when reaching 20 points in Time Attack', () {
      // Seed active missions directly with timeAttack20
      SharedPreferences.setMockInitialValues({
        'gold': 0,
        'active_missions_v1':
            '[{"type":"timeAttack20","progress":0},{"type":"shatterBarrier","progress":0},{"type":"totalBullseyes10","progress":0}]',
      });
      return StorageService.init().then((_) {
        final m = MissionManager()..load();
        final events = m.onBoardHit(
          zone: HitZone.inner,
          windAccel: 0.0,
          combo: 0,
          runScore: 20,
          mode: GameMode.timeAttack,
        );
        expect(events.length, 1);
        expect(events.first.title, MissionType.timeAttack20.title);
        expect(StorageService.gold, 50);
      });
    });
  });
}
