import 'dart:math' as math;
import 'dart:ui';

import '../config/game_constants.dart';
import '../config/shop_items.dart';

/// Complete visual palette for Day, Sunset, and Night phases.
class SkyPalette {
  const SkyPalette({
    required this.top,
    required this.bottom,
    required this.far,
    required this.near,
    required this.ground,
    required this.window,
    required this.windColor,
    required this.sunColor,
    required this.cloudColor,
    required this.windowAlpha,
    required this.starAlpha,
    required this.sunAlpha,
    required this.sunY,
    required this.moonAlpha,
    required this.cloudAlpha,
  });

  final Color top;
  final Color bottom;
  final Color far;
  final Color near;
  final Color ground;
  final Color window;
  final Color windColor;
  final Color sunColor;
  final Color cloudColor;
  final double windowAlpha;
  final double starAlpha;
  final double sunAlpha;
  final double sunY;
  final double moonAlpha;
  final double cloudAlpha;

  static double _lerpD(double a, double b, double t) => a + (b - a) * t;

  static SkyPalette lerp(SkyPalette a, SkyPalette b, double t) {
    return SkyPalette(
      top: Color.lerp(a.top, b.top, t) ?? b.top,
      bottom: Color.lerp(a.bottom, b.bottom, t) ?? b.bottom,
      far: Color.lerp(a.far, b.far, t) ?? b.far,
      near: Color.lerp(a.near, b.near, t) ?? b.near,
      ground: Color.lerp(a.ground, b.ground, t) ?? b.ground,
      window: Color.lerp(a.window, b.window, t) ?? b.window,
      windColor: Color.lerp(a.windColor, b.windColor, t) ?? b.windColor,
      sunColor: Color.lerp(a.sunColor, b.sunColor, t) ?? b.sunColor,
      cloudColor: Color.lerp(a.cloudColor, b.cloudColor, t) ?? b.cloudColor,
      windowAlpha: _lerpD(a.windowAlpha, b.windowAlpha, t),
      starAlpha: _lerpD(a.starAlpha, b.starAlpha, t),
      sunAlpha: _lerpD(a.sunAlpha, b.sunAlpha, t),
      sunY: _lerpD(a.sunY, b.sunY, t),
      moonAlpha: _lerpD(a.moonAlpha, b.moonAlpha, t),
      cloudAlpha: _lerpD(a.cloudAlpha, b.cloudAlpha, t),
    );
  }
}

/// Manages smooth 1.5s lerp transitions across Day -> Sunset -> Night phases.
class ThemeManager {
  ThemeManager()
    : _from = phases[0],
      _to = phases[0],
      _current = phases[0];

  static const SkyPalette day = SkyPalette(
    top: Color(0xFF4FA3D9),
    bottom: Color(0xFFA9D8F0),
    far: Color(0xFF6C8FB0),
    near: Color(0xFF4A6684),
    ground: Color(0xFF24425A),
    window: Color(0xFFFDE68A),
    windColor: Color(0xFF1E3A5F),
    sunColor: Color(0xFFFFF7D6),
    cloudColor: Color(0xFFFFFFFF),
    windowAlpha: 0.0,
    starAlpha: 0.0,
    sunAlpha: 1.0,
    sunY: 0.16,
    moonAlpha: 0.0,
    cloudAlpha: 0.85,
  );

  static const SkyPalette sunset = SkyPalette(
    top: Color(0xFF3B1D4A),
    bottom: Color(0xFFF28C5B),
    far: Color(0xFF5B2C4F),
    near: Color(0xFF3A1F3D),
    ground: Color(0xFF2A1630),
    window: Color(0xFFFDE68A),
    windColor: Color(0xFFFFE4E6),
    sunColor: Color(0xFFFB923C),
    cloudColor: Color(0xFFFBCFE8),
    windowAlpha: 0.35,
    starAlpha: 0.30,
    sunAlpha: 1.0,
    sunY: 0.60,
    moonAlpha: 0.0,
    cloudAlpha: 0.55,
  );

  static const SkyPalette night = SkyPalette(
    top: Color(0xFF090E1A),
    bottom: Color(0xFF0F172A),
    far: Color(0xFF131C31),
    near: Color(0xFF1A2540),
    ground: Color(0xFF1E293B),
    window: Color(0xFFFDE68A),
    windColor: Color(0xFFE2E8F0),
    sunColor: Color(0xFFFB923C),
    cloudColor: Color(0xFF334155),
    windowAlpha: 0.85,
    starAlpha: 1.0,
    sunAlpha: 0.0,
    sunY: 0.78,
    moonAlpha: 1.0,
    cloudAlpha: 0.12,
  );

  static const List<SkyPalette> phases = [day, sunset, night];

  /// Classic mode cycles every 5 points: 0..4 Day, 5..9 Sunset, 10..14 Night.
  static int phaseForClassicScore(int score) => (score ~/ 5) % phases.length;

  /// Time Attack mode cycles every 20 seconds: 0..19s Day, 20..39s Sunset, 40s+ Night.
  static int phaseForTimeAttack(double elapsedSeconds) =>
      (math.max(0, elapsedSeconds.floor()) ~/ 20) % phases.length;

  static int resolveTargetPhase({
    required int score,
    required SkyThemeMode mode,
    bool isTimeAttack = false,
    double timeAttackElapsed = 0.0,
  }) {
    return switch (mode) {
      SkyThemeMode.day => 0,
      SkyThemeMode.night => 2,
      SkyThemeMode.auto => isTimeAttack
          ? phaseForTimeAttack(timeAttackElapsed)
          : phaseForClassicScore(score),
    };
  }

  int _targetIndex = 0;
  SkyPalette _from;
  SkyPalette _to;
  SkyPalette _current;
  double _blendElapsed = GC.skyTransition;

  SkyPalette get current => _current;

  void update(
    double dt, {
    required int score,
    required SkyThemeMode mode,
    bool isTimeAttack = false,
    double timeAttackElapsed = 0.0,
  }) {
    final nextIdx = resolveTargetPhase(
      score: score,
      mode: mode,
      isTimeAttack: isTimeAttack,
      timeAttackElapsed: timeAttackElapsed,
    );
    if (nextIdx != _targetIndex) {
      _targetIndex = nextIdx;
      _from = _current;
      _to = phases[nextIdx];
      _blendElapsed = 0.0;
    }

    if (_blendElapsed < GC.skyTransition) {
      _blendElapsed = math.min(_blendElapsed + dt, GC.skyTransition);
      final t = (_blendElapsed / GC.skyTransition).clamp(0.0, 1.0);
      _current = SkyPalette.lerp(_from, _to, t);
    }
  }
}
