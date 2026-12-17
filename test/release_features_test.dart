import 'dart:io';
import 'dart:typed_data';

import 'package:bullseye_arc/config/game_constants.dart';
import 'package:bullseye_arc/config/shop_items.dart';
import 'package:bullseye_arc/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Release features: Daily reward, Stats & Reset', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await StorageService.init();
    });

    test('7-day daily login reward progression, same-day block, and reset', () async {
      final day1 = DateTime(2026, 12, 15, 10, 0);
      expect(StorageService.canClaimDailyReward(day1), isTrue);
      expect(StorageService.nextDailyRewardAmount(day1), 25);

      // Claim Day 1 -> +25 gold
      expect(await StorageService.claimDailyReward(day1), 25);
      expect(StorageService.gold, 25);

      // Same day second claim -> 0
      expect(StorageService.canClaimDailyReward(day1), isFalse);
      expect(await StorageService.claimDailyReward(day1), 0);
      expect(StorageService.gold, 25);

      // Next consecutive day -> Day 2 (+35 gold)
      final day2 = DateTime(2026, 12, 16, 9, 0);
      expect(StorageService.canClaimDailyReward(day2), isTrue);
      expect(await StorageService.claimDailyReward(day2), 35);
      expect(StorageService.gold, 60);

      // Skip a day (Dec 18) -> resets back to Day 1 (+25 gold)
      final day4Skipped = DateTime(2026, 12, 18, 9, 0);
      expect(StorageService.nextDailyStreakIndex(day4Skipped), 0);
      expect(await StorageService.claimDailyReward(day4Skipped), 25);
      expect(StorageService.gold, 85);

      // Walk through remaining 6 consecutive days to verify Day 7 (150) -> wrap to Day 1 (25)
      for (var offset = 1; offset <= 6; offset++) {
        final d = DateTime(2026, 12, 18 + offset, 12, 0);
        final expected = GC.dailyRewardSchedule[offset];
        expect(await StorageService.claimDailyReward(d), expected);
      }
      final wrappedDay = DateTime(2026, 12, 25, 12, 0);
      expect(await StorageService.claimDailyReward(wrappedDay), 25);
    });

    test('lifetime stats record accurately and resetAllProgress preserves settings', () async {
      await StorageService.setSoundMuted(true);
      await StorageService.setHapticEnabled(false);
      await StorageService.setThemeMode(SkyThemeMode.night);

      await StorageService.recordGameStarted();
      await StorageService.recordThrow();
      await StorageService.recordThrow();
      await StorageService.recordHit(isBull: true, combo: 4);
      await StorageService.recordBarrierShattered();
      await StorageService.addGold(90);
      await StorageService.saveBestFor(GameMode.classic, 33);

      expect(StorageService.gamesPlayed, 1);
      expect(StorageService.totalThrows, 2);
      expect(StorageService.totalHits, 1);
      expect(StorageService.totalBullseyes, 1);
      expect(StorageService.longestCombo, 4);
      expect(StorageService.barriersShattered, 1);

      await StorageService.resetAllProgress();

      // Progress cleared
      expect(StorageService.gamesPlayed, 0);
      expect(StorageService.totalThrows, 0);
      expect(StorageService.totalHits, 0);
      expect(StorageService.totalBullseyes, 0);
      expect(StorageService.longestCombo, 0);
      expect(StorageService.barriersShattered, 0);
      expect(StorageService.gold, 0);
      expect(StorageService.bestScoreFor(GameMode.classic), 0);

      // User preferences preserved
      expect(StorageService.soundMuted, isTrue);
      expect(StorageService.hapticEnabled, isFalse);
      expect(StorageService.themeMode, SkyThemeMode.night);
    });
  });

  group('Generated store icons', () {
    void verifyOpaque1024Png(String path) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: 'Missing icon: $path');
      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(10000));
      // PNG signature
      expect(
        bytes.sublist(0, 8),
        equals([137, 80, 78, 71, 13, 10, 26, 10]),
      );
      final bd = ByteData.sublistView(bytes);
      final width = bd.getUint32(16, Endian.big);
      final height = bd.getUint32(20, Endian.big);
      final colorType = bytes[25];
      expect(width, 1024);
      expect(height, 1024);
      expect(colorType, 2, reason: 'App Store icon must be opaque RGB (type 2)');
    }

    test('store master and iOS 1024x1024 icons are valid opaque PNGs', () {
      verifyOpaque1024Png('assets/icon/app_icon_1024.png');
      verifyOpaque1024Png(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      );
    });
  });
}
