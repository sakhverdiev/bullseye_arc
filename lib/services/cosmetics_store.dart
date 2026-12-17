import '../config/shop_items.dart';
import 'storage_service.dart';

/// Persistent ownership and equip state for dart styles and trail styles.
class CosmeticsStore {
  CosmeticsStore._();

  static const String _ownedDartsKey = 'owned_darts';
  static const String _selectedDartKey = 'selected_dart';
  static const String _ownedTrailsKey = 'owned_trails';
  static const String _selectedTrailKey = 'selected_trail';

  static Set<DartStyle> ownedDarts() {
    final result = <DartStyle>{DartStyle.classicNeon};
    final raw = StorageService.getStringList(_ownedDartsKey);
    if (raw != null) {
      for (final id in raw) {
        for (final s in DartStyle.values) {
          if (s.id == id) result.add(s);
        }
      }
    }
    return result;
  }

  static DartStyle selectedDart() {
    final raw = StorageService.getString(_selectedDartKey);
    final owned = ownedDarts();
    if (raw != null) {
      for (final s in DartStyle.values) {
        if (s.id == raw && owned.contains(s)) return s;
      }
    }
    return DartStyle.classicNeon;
  }

  static Future<bool> buyDart(DartStyle style) async {
    final owned = ownedDarts();
    if (owned.contains(style)) return true;
    final paid = await StorageService.spendGold(style.price);
    if (!paid) return false;
    owned.add(style);
    await StorageService.setStringList(
      _ownedDartsKey,
      owned.map((e) => e.id).toList(),
    );
    return true;
  }

  static Future<bool> selectDart(DartStyle style) async {
    if (!ownedDarts().contains(style)) return false;
    await StorageService.setString(_selectedDartKey, style.id);
    return true;
  }

  static Set<TrailStyle> ownedTrails() {
    final result = <TrailStyle>{TrailStyle.cyan};
    final raw = StorageService.getStringList(_ownedTrailsKey);
    if (raw != null) {
      for (final id in raw) {
        for (final s in TrailStyle.values) {
          if (s.id == id) result.add(s);
        }
      }
    }
    return result;
  }

  static TrailStyle selectedTrail() {
    final raw = StorageService.getString(_selectedTrailKey);
    final owned = ownedTrails();
    if (raw != null) {
      for (final s in TrailStyle.values) {
        if (s.id == raw && owned.contains(s)) return s;
      }
    }
    return TrailStyle.cyan;
  }

  static Future<bool> buyTrail(TrailStyle style) async {
    final owned = ownedTrails();
    if (owned.contains(style)) return true;
    final paid = await StorageService.spendGold(style.price);
    if (!paid) return false;
    owned.add(style);
    await StorageService.setStringList(
      _ownedTrailsKey,
      owned.map((e) => e.id).toList(),
    );
    return true;
  }

  static Future<bool> selectTrail(TrailStyle style) async {
    if (!ownedTrails().contains(style)) return false;
    await StorageService.setString(_selectedTrailKey, style.id);
    return true;
  }
}
