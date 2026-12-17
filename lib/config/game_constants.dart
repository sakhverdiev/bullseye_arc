import 'dart:math' as math;
import 'dart:ui';

/// Central configuration constants for Bullseye Arc.
class GC {
  GC._();

  // World coordinates (y-down; ground is y = 0, height h => y = -h)
  static const double launchX = 20.0;
  static const double launchHeight = 110.0;

  // Physics
  static const double gravity = 900.0;
  static const double vMin = 560.0;
  static const double vMax = 1900.0;
  static const double thetaDeg = 38.0;
  static const double thetaRad = thetaDeg * math.pi / 180.0;
  static const double oscillationSpeed = 1.2;
  static const double maxOscillationSpeed = 2.0;
  static const double maxWind = 220.0;

  // Target distance bounds (+50% over v1)
  static const double minTargetX = 570.0;
  static const double maxTargetXEarly = 975.0;
  static const double maxTargetX = 1140.0;

  // Board geometry (35% smaller height: 220 * 0.65 = 143)
  static const double boardHeight = 143.0;
  static const double boardHalfHeight = boardHeight / 2.0;
  static const double boardThickness = 24.0;
  static const double boardDepth = 16.0;
  static const double minGroundClearance = 20.0;

  // Hit zones (normalized radius r = |dy| / (boardHeight / 2))
  static const double bullRatioBase = 0.15;
  static const double bullRatioHard = 0.15 * 0.85; // 0.1275 from shot 15+
  static const double innerRatio = 0.60;
  static const double outerRatio = 1.0;

  // Dart geometry
  static const double dartLength = 70.0;

  // Colors
  static const Color bgColor = Color(0xFF0F172A);
  static const Color bgTopColor = Color(0xFF090E1A);
  static const Color groundColor = Color(0xFF1E293B);
  static const Color groundLineColor = Color(0xFF38BDF8);
  static const Color dartColor = Color(0xFF38BDF8);
  static const Color bullColor = Color(0xFFF43F5E);
  static const Color goldColor = Color(0xFFFACC15);
  static const Color outerRingColor = Color(0xFFE2E8F0);
  static const Color innerRingColor = Color(0xFF334155);
  static const Color boardFrameColor = Color(0xFF1E293B);
  static const Color barrierColor = Color(0xFFA855F7);

  // Obstacles & atmosphere (v3)
  static const int obstacleMinScore = 6;
  static const double barrierWidth = 14.0;
  static const double barrierHeight = 90.0;
  static const double ringRx = 9.0;
  static const double ringRy = 26.0;
  static const int ringBonusGold = 10;
  static const double skyTransition = 1.5;

  // Time Attack (60s) & Missions (v1.0)
  static const double timeAttackDuration = 60.0;
  static const double timeAttackBullBonus = 2.0;
  static const double timeAttackContinueBonus = 15.0;
  static const double timeAttackImpactHold = 0.35;
  static const double timeAttackTransitionDuration = 0.42;
  static const double timeAttackMissHold = 0.20;
  static const double timeAttackMissPassMargin = 280.0;
  static const int missionRewardGold = 50;
  static const double missionBannerDuration = 2.8;

  // Timings (seconds)
  static const double wobbleDuration = 0.4;
  static const double slowMoScale = 0.3;
  static const double slowMoDuration = 0.25;
  static const double slowMoTriggerDist = 40.0;
  static const double impactHoldDuration = 0.7;
  static const double transitionDuration = 0.75;
  static const double gameOverDelay = 0.7;
  static const double maxFlightTime = 6.0;
  static const double missPassMargin = 600.0;

  // Scoring & rewards
  static const int bullPoints = 3;
  static const int innerPoints = 2;
  static const int outerPoints = 1;
  static const int bullGold = 5;
  static const int innerGold = 2;
  static const int outerGold = 1;
  static const int fireModeComboThreshold = 3;

  // Release economy & metadata
  static const int continueGoldCost = 30;
  static const List<int> dailyRewardSchedule = [25, 35, 50, 65, 80, 100, 150];
  static const String appVersionLabel = 'v1.0.0';
}
