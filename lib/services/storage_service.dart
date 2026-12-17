import 'package:shared_preferences/shared_preferences.dart';

import '../config/game_constants.dart';
import '../config/shop_items.dart';

/// Local persistence service for scores, gold, theme, cosmetics, stats, and daily rewards.
class StorageService {
  StorageService._();

  static const String _bestScoreKey = 'best_score';
  static const String _bestTimeAttackKey = 'best_score_time_attack';
  static const String _goldKey = 'gold';
  static const String _themeModeKey = 'theme_mode';
  static const String _soundMutedKey = 'sound_muted';
  static const String _hapticEnabledKey = 'haptic_enabled';
  static const String _tutorialCompletedKey = 'tutorial_completed';

  // Lifetime stats keys
  static const String _statGamesPlayedKey = 'stat_games_played';
  static const String _statTotalThrowsKey = 'stat_total_throws';
  static const String _statTotalHitsKey = 'stat_total_hits';
  static const String _statTotalBullseyesKey = 'stat_total_bullseyes';
  static const String _statLongestComboKey = 'stat_longest_combo';
  static const String _statBarriersShatteredKey = 'stat_barriers_shattered';

  // Daily login reward keys
  static const String _dailyLastClaimDateKey = 'daily_last_claim_date';
  static const String _dailyStreakKey = 'daily_streak';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static int get bestScore => bestScoreFor(GameMode.classic);

  static int bestScoreFor(GameMode mode) {
    final key = mode == GameMode.timeAttack
        ? _bestTimeAttackKey
        : _bestScoreKey;
    return _prefs?.getInt(key) ?? 0;
  }

  static int get gold => _prefs?.getInt(_goldKey) ?? 0;

  static Future<void> saveBest(int score) =>
      saveBestFor(GameMode.classic, score);

  static Future<void> saveBestFor(GameMode mode, int score) async {
    if (score <= bestScoreFor(mode)) return;
    final key = mode == GameMode.timeAttack
        ? _bestTimeAttackKey
        : _bestScoreKey;
    await _prefs?.setInt(key, score);
  }

  static Future<void> addGold(int amount) async {
    if (amount <= 0) return;
    await _prefs?.setInt(_goldKey, gold + amount);
  }

  static Future<bool> spendGold(int amount) async {
    if (amount <= 0) return true;
    final current = gold;
    if (current < amount) return false;
    await _prefs?.setInt(_goldKey, current - amount);
    return true;
  }

  static int? getInt(String key) => _prefs?.getInt(key);

  static Future<void> setInt(String key, int value) async {
    await _prefs?.setInt(key, value);
  }

  static String? getString(String key) => _prefs?.getString(key);

  static Future<void> setString(String key, String value) async {
    await _prefs?.setString(key, value);
  }

  static List<String>? getStringList(String key) => _prefs?.getStringList(key);

  static Future<void> setStringList(String key, List<String> value) async {
    await _prefs?.setStringList(key, value);
  }

  static SkyThemeMode get themeMode {
    final raw = _prefs?.getString(_themeModeKey);
    if (raw == null) return SkyThemeMode.auto;
    for (final mode in SkyThemeMode.values) {
      if (mode.name == raw) return mode;
    }
    return SkyThemeMode.auto;
  }

  static Future<void> setThemeMode(SkyThemeMode mode) async {
    await _prefs?.setString(_themeModeKey, mode.name);
  }

  static bool get soundMuted => _prefs?.getBool(_soundMutedKey) ?? false;

  static Future<void> setSoundMuted(bool muted) async {
    await _prefs?.setBool(_soundMutedKey, muted);
  }

  static bool get hapticEnabled => _prefs?.getBool(_hapticEnabledKey) ?? true;

  static Future<void> setHapticEnabled(bool enabled) async {
    await _prefs?.setBool(_hapticEnabledKey, enabled);
  }

  static bool get tutorialCompleted =>
      _prefs?.getBool(_tutorialCompletedKey) ?? false;

  static Future<void> setTutorialCompleted(bool completed) async {
    await _prefs?.setBool(_tutorialCompletedKey, completed);
  }

  // --- Lifetime stats ---

  static int get gamesPlayed => _prefs?.getInt(_statGamesPlayedKey) ?? 0;
  static int get totalThrows => _prefs?.getInt(_statTotalThrowsKey) ?? 0;
  static int get totalHits => _prefs?.getInt(_statTotalHitsKey) ?? 0;
  static int get totalBullseyes => _prefs?.getInt(_statTotalBullseyesKey) ?? 0;
  static int get longestCombo => _prefs?.getInt(_statLongestComboKey) ?? 0;
  static int get barriersShattered =>
      _prefs?.getInt(_statBarriersShatteredKey) ?? 0;

  static Future<void> recordGameStarted() async {
    await _prefs?.setInt(_statGamesPlayedKey, gamesPlayed + 1);
  }

  static Future<void> recordThrow() async {
    await _prefs?.setInt(_statTotalThrowsKey, totalThrows + 1);
  }

  static Future<void> recordHit({
    required bool isBull,
    required int combo,
  }) async {
    await _prefs?.setInt(_statTotalHitsKey, totalHits + 1);
    if (isBull) {
      await _prefs?.setInt(_statTotalBullseyesKey, totalBullseyes + 1);
    }
    if (combo > longestCombo) {
      await _prefs?.setInt(_statLongestComboKey, combo);
    }
  }

  static Future<void> recordBarrierShattered() async {
    await _prefs?.setInt(_statBarriersShatteredKey, barriersShattered + 1);
  }

  // --- 7-day Daily Login Reward ---

  static String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime? _parseDateKey(String? raw) {
    if (raw == null) return null;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static bool canClaimDailyReward([DateTime? now]) {
    final t = now ?? DateTime.now();
    return _prefs?.getString(_dailyLastClaimDateKey) != _dateKey(t);
  }

  static int nextDailyStreakIndex([DateTime? now]) {
    final t = now ?? DateTime.now();
    final today = DateTime(t.year, t.month, t.day);
    final last = _parseDateKey(_prefs?.getString(_dailyLastClaimDateKey));
    if (last == null) return 0;

    final stored = (_prefs?.getInt(_dailyStreakKey) ?? 0).clamp(
      0,
      GC.dailyRewardSchedule.length - 1,
    );
    final diffDays = today.difference(last).inDays;
    if (diffDays == 0) return stored;
    if (diffDays == 1) {
      return (stored + 1) % GC.dailyRewardSchedule.length;
    }
    return 0;
  }

  static int nextDailyRewardAmount([DateTime? now]) =>
      GC.dailyRewardSchedule[nextDailyStreakIndex(now)];

  static Future<int> claimDailyReward([DateTime? now]) async {
    final t = now ?? DateTime.now();
    if (!canClaimDailyReward(t)) return 0;
    final idx = nextDailyStreakIndex(t);
    final amount = GC.dailyRewardSchedule[idx];
    await _prefs?.setInt(_dailyStreakKey, idx);
    await _prefs?.setString(_dailyLastClaimDateKey, _dateKey(t));
    await addGold(amount);
    return amount;
  }

  /// Clears gameplay progress, scores, gold, cosmetics, missions, and stats
  /// while preserving user sound, haptic, and sky theme preferences.
  static Future<void> resetAllProgress() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final keepSound = soundMuted;
    final keepHaptic = hapticEnabled;
    final keepTheme = themeMode;
    await prefs.clear();
    await prefs.setBool(_soundMutedKey, keepSound);
    await prefs.setBool(_hapticEnabledKey, keepHaptic);
    await prefs.setString(_themeModeKey, keepTheme.name);
  }
}
