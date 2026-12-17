import 'dart:ui';

import 'game_constants.dart';

/// Playable game modes.
enum GameMode { classic, timeAttack }

/// Controls whether the sky follows the score/time cycle or stays fixed.
enum SkyThemeMode { auto, day, night }

/// Unlockable procedural dart designs (v1.0 catalog).
enum DartStyle {
  classicNeon(displayName: 'CLASSIC NEON', price: 0),
  ninjaKunai(displayName: 'NINJA KUNAI', price: 100),
  laserSpear(displayName: 'LASER SPEAR', price: 250),
  paperPlane(displayName: 'PAPER PLANE', price: 400),
  goldenArrow(displayName: 'GOLDEN ARROW', price: 600);

  const DartStyle({required this.displayName, required this.price});

  String get id => name;
  final String displayName;
  final int price;
}

/// Unlockable procedural trail effects (v1.0 catalog).
enum TrailStyle {
  cyan(displayName: 'CYAN GLOW', price: 0, color: GC.dartColor),
  flame(displayName: 'FLAME TRAIL', price: 150, color: Color(0xFFF97316)),
  electric(displayName: 'ELECTRIC SPARK', price: 300, color: Color(0xFF818CF8)),
  rainbow(displayName: 'RAINBOW RIBBON', price: 500, color: Color(0xFFFFFFFF));

  const TrailStyle({
    required this.displayName,
    required this.price,
    required this.color,
  });

  String get id => name;
  final String displayName;
  final int price;
  final Color color;

  bool get isRainbow => this == TrailStyle.rainbow;
}
