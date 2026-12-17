import 'dart:convert';
import 'dart:math' as math;

import '../components/target_component.dart';
import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../services/storage_service.dart';

/// Mission templates drawn into the 3 active mission slots.
enum MissionType {
  ringsInRun(
    title: 'Pass through 2 gold rings in one run',
    target: 2,
    singleRun: true,
  ),
  windyBullseye(
    title: 'Hit a Bullseye in wind > 1.0',
    target: 1,
    singleRun: false,
  ),
  hitStreak5(
    title: 'Land 5 hits in a row',
    target: 5,
    singleRun: true,
  ),
  timeAttack20(
    title: 'Score 20 points in Time Attack',
    target: 20,
    singleRun: true,
  ),
  shatterBarrier(
    title: 'Shatter a barrier in Fire Mode',
    target: 1,
    singleRun: false,
  ),
  totalBullseyes10(
    title: 'Score 10 Bullseyes in total',
    target: 10,
    singleRun: false,
  ),
  reachFireMode(
    title: 'Activate Fire Mode (3x Bullseye)',
    target: 1,
    singleRun: false,
  ),
  classicScore25(
    title: 'Score 25 points in Classic mode',
    target: 25,
    singleRun: true,
  );

  const MissionType({
    required this.title,
    required this.target,
    required this.singleRun,
  });

  final String title;
  final int target;
  final bool singleRun;

  static MissionType? fromId(String id) {
    for (final t in MissionType.values) {
      if (t.name == id) return t;
    }
    return null;
  }
}

/// Snapshot of a single active mission and its progress.
class ActiveMission {
  const ActiveMission({required this.type, required this.progress});

  final MissionType type;
  final int progress;

  String get title => type.title;
  int get target => type.target;
  double get fraction => (progress / target).clamp(0.0, 1.0);

  ActiveMission copyWith({int? progress}) =>
      ActiveMission(type: type, progress: progress ?? this.progress);

  Map<String, Object> toJson() => {
    'type': type.name,
    'progress': progress,
  };

  static ActiveMission? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['type'];
    final prog = raw['progress'];
    if (id is! String || prog is! int) return null;
    final type = MissionType.fromId(id);
    if (type == null) return null;
    return ActiveMission(
      type: type,
      progress: prog.clamp(0, type.target),
    );
  }
}

/// Banner payload emitted whenever a mission completes.
class MissionBannerEvent {
  const MissionBannerEvent({required this.title, required this.reward});

  final String title;
  final int reward;
}

/// Manages 3 active mini missions, persistence, +50 Gold rewards, and rotation.
class MissionManager {
  static const String _missionsKey = 'active_missions_v1';
  static const String _cursorKey = 'mission_pool_cursor';
  static const int activeCount = 3;

  final List<ActiveMission> _active = [];
  int _poolCursor = 0;

  List<ActiveMission> get active => List<ActiveMission>.unmodifiable(_active);

  void load() {
    _active.clear();
    _poolCursor = StorageService.getInt(_cursorKey) ?? 0;

    final raw = StorageService.getString(_missionsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final seen = <MissionType>{};
          for (final item in decoded) {
            final parsed = ActiveMission.fromJson(item);
            if (parsed != null &&
                !seen.contains(parsed.type) &&
                _active.length < activeCount) {
              seen.add(parsed.type);
              _active.add(parsed);
            }
          }
        }
      } catch (_) {
        _active.clear();
      }
    }

    while (_active.length < activeCount) {
      _active.add(ActiveMission(type: _nextUnusedType(), progress: 0));
    }
    _persist();
  }

  void onRunStart(GameMode mode) {
    var changed = false;
    for (var i = 0; i < _active.length; i++) {
      if (_active[i].type.singleRun && _active[i].progress != 0) {
        _active[i] = _active[i].copyWith(progress: 0);
        changed = true;
      }
    }
    if (changed) _persist();
  }

  void onMiss() {
    var changed = false;
    for (var i = 0; i < _active.length; i++) {
      if (_active[i].type == MissionType.hitStreak5 &&
          _active[i].progress != 0) {
        _active[i] = _active[i].copyWith(progress: 0);
        changed = true;
      }
    }
    if (changed) _persist();
  }

  List<MissionBannerEvent> onRingPassed() {
    return _applyUpdate((m) {
      if (m.type == MissionType.ringsInRun) {
        return m.progress + 1;
      }
      return m.progress;
    });
  }

  List<MissionBannerEvent> onBarrierShattered() {
    return _applyUpdate((m) {
      if (m.type == MissionType.shatterBarrier) {
        return m.progress + 1;
      }
      return m.progress;
    });
  }

  List<MissionBannerEvent> onBoardHit({
    required HitZone zone,
    required double windAccel,
    required int combo,
    required int runScore,
    required GameMode mode,
  }) {
    final isBull = zone == HitZone.bull;
    final windStrength = windAccel.abs() / 30.0;

    return _applyUpdate((m) {
      switch (m.type) {
        case MissionType.hitStreak5:
          return m.progress + 1;
        case MissionType.totalBullseyes10:
          return isBull ? m.progress + 1 : m.progress;
        case MissionType.windyBullseye:
          return (isBull && windStrength > 1.0) ? m.progress + 1 : m.progress;
        case MissionType.reachFireMode:
          return combo >= GC.fireModeComboThreshold
              ? m.progress + 1
              : m.progress;
        case MissionType.timeAttack20:
          return mode == GameMode.timeAttack
              ? math.max(m.progress, runScore)
              : m.progress;
        case MissionType.classicScore25:
          return mode == GameMode.classic
              ? math.max(m.progress, runScore)
              : m.progress;
        case MissionType.ringsInRun:
        case MissionType.shatterBarrier:
          return m.progress;
      }
    });
  }

  List<MissionBannerEvent> _applyUpdate(
    int Function(ActiveMission m) computeProgress,
  ) {
    final completed = <MissionBannerEvent>[];
    var changed = false;

    for (var i = 0; i < _active.length; i++) {
      final curr = _active[i];
      final nextProg = computeProgress(curr);
      if (nextProg == curr.progress) continue;
      changed = true;
      if (nextProg >= curr.target) {
        completed.add(
          MissionBannerEvent(
            title: curr.title,
            reward: GC.missionRewardGold,
          ),
        );
        StorageService.addGold(GC.missionRewardGold);
        _active[i] = ActiveMission(
          type: _nextUnusedType(excludingIndex: i),
          progress: 0,
        );
      } else {
        _active[i] = curr.copyWith(progress: nextProg);
      }
    }

    if (changed) _persist();
    return completed;
  }

  MissionType _nextUnusedType({int? excludingIndex}) {
    final used = <MissionType>{};
    for (var i = 0; i < _active.length; i++) {
      if (i != excludingIndex) {
        used.add(_active[i].type);
      }
    }
    const pool = MissionType.values;
    for (var offset = 0; offset < pool.length; offset++) {
      final candidate = pool[(_poolCursor + offset) % pool.length];
      if (!used.contains(candidate)) {
        _poolCursor = (_poolCursor + offset + 1) % pool.length;
        return candidate;
      }
    }
    final fallback = pool[_poolCursor % pool.length];
    _poolCursor = (_poolCursor + 1) % pool.length;
    return fallback;
  }

  void _persist() {
    final payload = jsonEncode(_active.map((m) => m.toJson()).toList());
    StorageService.setString(_missionsKey, payload);
    StorageService.setInt(_cursorKey, _poolCursor);
  }
}
