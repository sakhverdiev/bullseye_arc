import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' show ParticleSystemComponent;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../components/dart_component.dart';
import '../components/obstacles.dart';
import '../components/particle_effects.dart';
import '../components/power_bar_component.dart';
import '../components/sky_background.dart';
import '../components/target_component.dart';
import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../services/audio_service.dart';
import '../services/cosmetics_store.dart';
import '../services/storage_service.dart';
import 'ballistics.dart';
import 'difficulty_manager.dart';
import 'mission_manager.dart';

enum GameState {
  menu,
  aiming,
  charging,
  flying,
  impact,
  transitioning,
  gameOver,
}

/// Main FlameGame for Bullseye Arc.
class DartGame extends FlameGame {
  final DifficultyManager difficulty = const DifficultyManager();
  final math.Random _rng = math.Random();

  GameState state = GameState.menu;

  final ValueNotifier<GameMode> gameMode =
      ValueNotifier<GameMode>(GameMode.classic);
  final ValueNotifier<double> timeRemaining =
      ValueNotifier<double>(GC.timeAttackDuration);
  final ValueNotifier<int> score = ValueNotifier<int>(0);
  final ValueNotifier<int> best = ValueNotifier<int>(0);
  final ValueNotifier<int> gold = ValueNotifier<int>(0);
  final ValueNotifier<int> combo = ValueNotifier<int>(0);
  final ValueNotifier<double> wind = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> fireMode = ValueNotifier<bool>(false);
  final ValueNotifier<SkyThemeMode> themeMode =
      ValueNotifier<SkyThemeMode>(SkyThemeMode.auto);
  final ValueNotifier<DartStyle> dartStyle =
      ValueNotifier<DartStyle>(DartStyle.classicNeon);
  final ValueNotifier<TrailStyle> trailStyle =
      ValueNotifier<TrailStyle>(TrailStyle.cyan);
  final ValueNotifier<List<ActiveMission>> activeMissions =
      ValueNotifier<List<ActiveMission>>(const []);
  final ValueNotifier<MissionBannerEvent?> missionBanner =
      ValueNotifier<MissionBannerEvent?>(null);
  final ValueNotifier<bool> soundMuted = ValueNotifier<bool>(false);
  final ValueNotifier<bool> hapticEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<bool> isPaused = ValueNotifier<bool>(false);

  final MissionManager missions = MissionManager();
  final List<MissionBannerEvent> _bannerQueue = <MissionBannerEvent>[];
  double _bannerTimer = 0.0;
  String _shopReturnOverlay = 'menu';
  String _statsReturnOverlay = 'menu';
  bool _showTutorial = false;

  int shotIndex = 0;
  bool continueUsed = false;
  bool isNewBest = false;
  double power = 0.0;
  int powerDir = 1;
  int _lastPowerQuarter = 0;

  double timeScale = 1.0;
  double _slowMoTimer = 0.0;
  bool _slowMoUsedThisThrow = false;

  double _shakeAmp = 0.0;
  double _shakeTimer = 0.0;
  static const double _shakeDuration = 0.25;

  double _fireTrailTimer = 0.0;

  late TargetComponent target;
  DartComponent? activeDart;
  DartTrailComponent? _activeTrail;

  final SkyBackground bg = SkyBackground();
  BarrierComponent? _barrier;
  BonusRingComponent? _ring;
  bool _ringPassed = false;
  double _obstacleTop = 0.0;

  final Set<int> _ignoredPointers = <int>{};
  int? _chargingPointer;

  double _stateTimer = 0.0;
  bool _pendingGameOver = false;
  bool _pendingFastMissReset = false;
  double _timeAttackElapsed = 0.0;
  double _currentTransitionDuration = GC.transitionDuration;

  bool get isTimeAttack => gameMode.value == GameMode.timeAttack;

  Vector2 _aimCamCenter = Vector2(300, -200);
  double _aimCamZoom = 1.0;
  Vector2 _camBasePos = Vector2(300, -200);

  // Transition camera interpolation state
  Vector2 _transFromPos = Vector2.zero();
  double _transFromZoom = 1.0;
  double _transElapsed = 0.0;

  static double _easeInOutCubic(double t) {
    return t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    best.value = StorageService.bestScoreFor(gameMode.value);
    gold.value = StorageService.gold;
    themeMode.value = StorageService.themeMode;
    soundMuted.value = StorageService.soundMuted;
    AudioService.muted = soundMuted.value;
    hapticEnabled.value = StorageService.hapticEnabled;
    _showTutorial = !StorageService.tutorialCompleted;
    dartStyle.value = CosmeticsStore.selectedDart();
    trailStyle.value = CosmeticsStore.selectedTrail();
    missions.load();
    activeMissions.value = missions.active;
    bg.update(GC.skyTransition, 0, mode: themeMode.value);

    world.add(GroundComponent());
    world.add(LauncherStandComponent());
    world.add(TrajectoryHintComponent());

    final initialConfig = difficulty.configFor(0, _rng);
    target = TargetComponent(config: initialConfig);
    world.add(target);

    camera.viewport.add(PowerBarComponent());

    _spawnIdleDart();
    _recomputeAimCamera();
    _camBasePos = _aimCamCenter.clone();
    camera.viewfinder.position = _camBasePos.clone();
    camera.viewfinder.zoom = _aimCamZoom;
    state = GameState.menu;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) {
      _recomputeAimCamera();
      if (state == GameState.aiming ||
          state == GameState.charging ||
          state == GameState.menu) {
        _camBasePos = _aimCamCenter.clone();
        camera.viewfinder.position = _camBasePos.clone();
        camera.viewfinder.zoom = _aimCamZoom;
      }
    }
  }

  void setGameMode(GameMode mode) {
    gameMode.value = mode;
    best.value = StorageService.bestScoreFor(mode);
  }

  void startRun([GameMode? mode]) {
    if (mode != null) {
      setGameMode(mode);
    }
    best.value = StorageService.bestScoreFor(gameMode.value);
    score.value = 0;
    combo.value = 0;
    fireMode.value = false;
    shotIndex = 0;
    continueUsed = false;
    isNewBest = false;
    power = 0.0;
    powerDir = 1;
    _lastPowerQuarter = 0;
    _pendingGameOver = false;
    _pendingFastMissReset = false;
    timeRemaining.value = GC.timeAttackDuration;
    _timeAttackElapsed = 0.0;
    _currentTransitionDuration = GC.transitionDuration;
    timeScale = 1.0;
    _slowMoTimer = 0.0;
    _slowMoUsedThisThrow = false;
    _shakeTimer = 0.0;

    // Zero-delay instant restart: clear lingering particles/texts and input locks
    for (final child in world.children.toList()) {
      if (child is FloatingText || child is ParticleSystemComponent) {
        child.removeFromParent();
      }
    }
    _chargingPointer = null;
    _ignoredPointers.clear();
    isPaused.value = false;
    overlays.remove('pause');

    StorageService.recordGameStarted();
    final config = difficulty.configFor(0, _rng);
    target.snapTo(config);
    wind.value = config.wind;
    _ringPassed = false;
    _applyObstaclePlan(ObstaclePlan.none);
    missions.onRunStart(gameMode.value);
    activeMissions.value = missions.active;

    _spawnIdleDart();
    _recomputeAimCamera();
    _camBasePos = _aimCamCenter.clone();
    camera.viewfinder.position = _camBasePos.clone();
    camera.viewfinder.zoom = _aimCamZoom;

    overlays.remove('menu');
    overlays.remove('shop');
    overlays.remove('gameOver');
    overlays.add('hud');
    if (_showTutorial) {
      overlays.add('tutorial');
    } else {
      overlays.remove('tutorial');
    }
    state = GameState.aiming;
  }

  void toggleSound() {
    final next = !soundMuted.value;
    soundMuted.value = next;
    AudioService.muted = next;
    StorageService.setSoundMuted(next);
  }

  void toggleHaptic() {
    final next = !hapticEnabled.value;
    hapticEnabled.value = next;
    StorageService.setHapticEnabled(next);
  }

  void _hapticSelection() {
    if (hapticEnabled.value) HapticFeedback.selectionClick();
  }

  void _hapticLight() {
    if (hapticEnabled.value) HapticFeedback.lightImpact();
  }

  void _hapticMedium() {
    if (hapticEnabled.value) HapticFeedback.mediumImpact();
  }

  void _hapticHeavy() {
    if (hapticEnabled.value) HapticFeedback.heavyImpact();
  }

  void cycleThemeMode() {
    final next = switch (themeMode.value) {
      SkyThemeMode.auto => SkyThemeMode.day,
      SkyThemeMode.day => SkyThemeMode.night,
      SkyThemeMode.night => SkyThemeMode.auto,
    };
    themeMode.value = next;
    StorageService.setThemeMode(next);
  }

  Future<bool> purchaseDart(DartStyle style) async {
    final ok = await CosmeticsStore.buyDart(style);
    if (!ok) return false;
    gold.value = StorageService.gold;
    await CosmeticsStore.selectDart(style);
    dartStyle.value = style;
    _refreshIdleDart();
    AudioService.play(Sfx.ring);
    return true;
  }

  Future<bool> equipDart(DartStyle style) async {
    final ok = await CosmeticsStore.selectDart(style);
    if (!ok) return false;
    dartStyle.value = style;
    _refreshIdleDart();
    return true;
  }

  Future<bool> purchaseTrail(TrailStyle style) async {
    final ok = await CosmeticsStore.buyTrail(style);
    if (!ok) return false;
    gold.value = StorageService.gold;
    await CosmeticsStore.selectTrail(style);
    trailStyle.value = style;
    _refreshIdleDart();
    AudioService.play(Sfx.ring);
    return true;
  }

  Future<bool> equipTrail(TrailStyle style) async {
    final ok = await CosmeticsStore.selectTrail(style);
    if (!ok) return false;
    trailStyle.value = style;
    _refreshIdleDart();
    return true;
  }

  void _refreshIdleDart() {
    if ((state == GameState.menu || state == GameState.aiming) &&
        (activeDart == null || activeDart!.dartState == DartState.idle)) {
      _spawnIdleDart();
    }
  }

  void openShop({String from = 'menu'}) {
    _shopReturnOverlay = from;
    overlays.remove(from);
    overlays.add('shop');
  }

  void closeShop() {
    overlays.remove('shop');
    overlays.add(_shopReturnOverlay);
  }

  void openStats({String from = 'menu'}) {
    _statsReturnOverlay = from;
    overlays.remove(from);
    overlays.add('stats');
  }

  void closeStats() {
    overlays.remove('stats');
    overlays.add(_statsReturnOverlay);
  }

  void openAbout() {
    overlays.add('about');
  }

  void closeAbout() {
    overlays.remove('about');
  }

  bool get _isPausableState =>
      state == GameState.aiming ||
      state == GameState.charging ||
      state == GameState.flying ||
      state == GameState.impact ||
      state == GameState.transitioning;

  void pauseGame() {
    if (isPaused.value || !_isPausableState) return;
    if (state == GameState.charging) {
      power = 0.0;
      powerDir = 1;
      _chargingPointer = null;
      state = GameState.aiming;
    }
    _ignoredPointers.clear();
    isPaused.value = true;
    overlays.add('pause');
  }

  void pauseFromLifecycle() => pauseGame();

  void resumeGame() {
    if (!isPaused.value) return;
    isPaused.value = false;
    _chargingPointer = null;
    _ignoredPointers.clear();
    overlays.remove('pause');
  }

  bool handleBackNavigation() {
    if (overlays.isActive('about')) {
      closeAbout();
      return true;
    }
    if (overlays.isActive('shop')) {
      closeShop();
      return true;
    }
    if (overlays.isActive('stats')) {
      closeStats();
      return true;
    }
    if (isPaused.value) {
      resumeGame();
      return true;
    }
    if (_isPausableState) {
      pauseGame();
      return true;
    }
    if (state == GameState.gameOver) {
      goToMenu();
      return true;
    }
    return false;
  }

  Future<bool> continueWithGold() async {
    if (continueUsed) return false;
    final paid = await StorageService.spendGold(GC.continueGoldCost);
    if (!paid) return false;
    gold.value = StorageService.gold;
    AudioService.play(Sfx.ring);
    continueRun();
    return true;
  }

  Future<int> claimDailyReward() async {
    final amount = await StorageService.claimDailyReward();
    if (amount > 0) {
      gold.value = StorageService.gold;
      AudioService.play(Sfx.bullseye);
    }
    return amount;
  }

  Future<void> resetAllData() async {
    await StorageService.resetAllProgress();
    best.value = StorageService.bestScoreFor(gameMode.value);
    gold.value = StorageService.gold;
    dartStyle.value = CosmeticsStore.selectedDart();
    trailStyle.value = CosmeticsStore.selectedTrail();
    missions.load();
    activeMissions.value = missions.active;
    _showTutorial = true;
    _refreshIdleDart();
  }

  void _handleMissionEvents(List<MissionBannerEvent> events) {
    activeMissions.value = missions.active;
    if (events.isEmpty) return;
    gold.value = StorageService.gold;
    AudioService.play(Sfx.ring);
    _bannerQueue.addAll(events);
    if (missionBanner.value == null && _bannerQueue.isNotEmpty) {
      missionBanner.value = _bannerQueue.removeAt(0);
      _bannerTimer = GC.missionBannerDuration;
    }
  }

  void goToMenu() {
    isPaused.value = false;
    overlays.remove('pause');
    overlays.remove('gameOver');
    overlays.remove('hud');
    overlays.remove('shop');
    overlays.remove('stats');
    overlays.remove('about');
    overlays.remove('tutorial');
    overlays.add('menu');
    state = GameState.menu;
    _spawnIdleDart();
  }

  void continueRun() {
    isPaused.value = false;
    overlays.remove('pause');
    continueUsed = true;
    combo.value = 0;
    fireMode.value = false;
    power = 0.0;
    powerDir = 1;
    _lastPowerQuarter = 0;
    _pendingGameOver = false;
    _pendingFastMissReset = false;
    if (isTimeAttack) {
      timeRemaining.value = GC.timeAttackContinueBonus;
    }
    timeScale = 1.0;
    _slowMoTimer = 0.0;
    _slowMoUsedThisThrow = false;
    _shakeTimer = 0.0;
    _ringPassed = false;
    _ring?.resetCollected();

    _spawnIdleDart();
    _recomputeAimCamera();
    _camBasePos = _aimCamCenter.clone();
    camera.viewfinder.position = _camBasePos.clone();
    camera.viewfinder.zoom = _aimCamZoom;

    overlays.remove('gameOver');
    overlays.add('hud');
    state = GameState.aiming;
  }

  void ignorePointer(int pointer) {
    _ignoredPointers.add(pointer);
  }

  void onPress([int pointer = 0]) {
    if (_ignoredPointers.remove(pointer)) return;
    if (isPaused.value || state != GameState.aiming) return;
    _chargingPointer = pointer;
    power = 0.0;
    powerDir = 1;
    _lastPowerQuarter = 0;
    state = GameState.charging;
  }

  void onRelease([int pointer = 0]) {
    _ignoredPointers.remove(pointer);
    if (isPaused.value || state != GameState.charging) return;
    if (_chargingPointer != null && _chargingPointer != pointer) return;
    _chargingPointer = null;
    final dart = activeDart;
    if (dart == null) return;
    final v0 = Ballistics.v0FromPower(power);
    _slowMoUsedThisThrow = false;
    _fireTrailTimer = 0.0;
    _ringPassed = false;
    dart.launch(v0: v0, wind: target.config.wind);
    StorageService.recordThrow();
    AudioService.play(Sfx.whoosh);
    if (_showTutorial) {
      _showTutorial = false;
      overlays.remove('tutorial');
      StorageService.setTutorialCompleted(true);
    }
    state = GameState.flying;
  }

  void _applyObstaclePlan(ObstaclePlan plan) {
    _barrier?.removeFromParent();
    _barrier = null;
    _ring?.removeFromParent();
    _ring = null;

    var top = 0.0;
    if (plan.barrier != null) {
      final b = BarrierComponent(plan.barrier!);
      _barrier = b;
      world.add(b);
      top = math.max(
        top,
        plan.barrier!.baseHeight + plan.barrier!.amplitude + GC.barrierHeight / 2.0,
      );
    }
    if (plan.ring != null) {
      final r = BonusRingComponent(plan.ring!);
      _ring = r;
      world.add(r);
      top = math.max(top, plan.ring!.height + GC.ringRy + 10.0);
    }
    _obstacleTop = top;
  }

  void _spawnIdleDart() {
    activeDart?.removeFromParent();
    _activeTrail?.removeFromParent();
    final dart = DartComponent(
      fireMode: fireMode.value,
      style: dartStyle.value,
    );
    final trail = DartTrailComponent(
      dart,
      trailStyle: trailStyle.value,
    );
    activeDart = dart;
    _activeTrail = trail;
    world.add(trail);
    world.add(dart);
  }

  /// Aspect-ratio-aware aim camera framing (9:16 portrait & landscape/square).
  static ({Vector2 center, double zoom}) computeAimCamera({
    required Vector2 viewportSize,
    required TargetConfig cfg,
    double obstacleTop = 0.0,
  }) {
    final aspect = viewportSize.x / viewportSize.y;
    final isPortrait = aspect < 0.85;

    final rightPad = isPortrait ? 85.0 : 140.0;
    final baseLeftPad = isPortrait ? 75.0 : 110.0;
    final spanRight = cfg.targetX + rightPad - GC.launchX;
    // Exact closed-form left padding so launchX projects >= 56px from left edge
    const desiredLeftPx = 56.0;
    final minLeftPad = viewportSize.x > desiredLeftPx + 20.0
        ? desiredLeftPx * spanRight / (viewportSize.x - desiredLeftPx)
        : baseLeftPad;
    final actualLeftPad = math.max(baseLeftPad, minLeftPad);

    final minX = GC.launchX - actualLeftPad;
    final maxX = cfg.targetX + rightPad;
    final boxW = maxX - minX;

    final targetBoxH =
        cfg.centerHeight + GC.boardHalfHeight + cfg.amplitude + 150.0;
    final boxH = math.max(targetBoxH, obstacleTop + 80.0);

    final usableVerticalFrac = isPortrait ? 0.62 : 0.75;
    final zoomX = viewportSize.x / boxW;
    final zoomY = (viewportSize.y * usableVerticalFrac) / boxH;
    final zoom = math.min(zoomX, zoomY).clamp(0.16, 2.5);

    final centerX = (minX + maxX) / 2.0;
    final groundScreenFrac = isPortrait ? 0.72 : 0.82;
    var centerY = -(groundScreenFrac - 0.5) * viewportSize.y / zoom;

    // Ensure top of target and any obstacle are visible
    final boardTopY = -(cfg.centerHeight + cfg.amplitude + GC.boardHalfHeight);
    final highestTopY = obstacleTop > 0
        ? math.min(boardTopY, -obstacleTop)
        : boardTopY;
    final visibleTopY = centerY - (viewportSize.y * 0.42) / zoom;
    if (highestTopY < visibleTopY) {
      centerY -= (visibleTopY - highestTopY) + 30.0;
    }

    return (center: Vector2(centerX, centerY), zoom: zoom);
  }

  void _recomputeAimCamera() {
    if (size.x <= 0 || size.y <= 0) return;
    final framed = computeAimCamera(
      viewportSize: size,
      cfg: target.config,
      obstacleTop: _obstacleTop,
    );
    _aimCamCenter = framed.center;
    _aimCamZoom = framed.zoom;
  }

  @override
  void render(Canvas canvas) {
    bg.render(canvas, size, camera.viewfinder.position, camera.viewfinder.zoom);
    bg.renderWind(canvas, size, wind.value);
    super.render(canvas);
  }

  @override
  void update(double dt) {
    if (isPaused.value) {
      // Freeze gameplay & timer while paused, but still allow instant sky theme toggles.
      bg.update(
        0.0,
        score.value,
        wind: 0.0,
        mode: themeMode.value,
        isTimeAttack: isTimeAttack,
        timeAttackElapsed: _timeAttackElapsed,
      );
      _applyCameraWithShake();
      return;
    }

    // Real-time slow-mo timer
    if (_slowMoTimer > 0.0) {
      _slowMoTimer -= dt;
      if (_slowMoTimer <= 0.0) {
        _slowMoTimer = 0.0;
        timeScale = 1.0;
      }
    }

    // Real-time screen shake timer
    if (_shakeTimer > 0.0) {
      _shakeTimer = (_shakeTimer - dt).clamp(0.0, _shakeDuration);
    }

    // Real-time mission completion banner timer
    if (missionBanner.value != null) {
      _bannerTimer -= dt;
      if (_bannerTimer <= 0.0) {
        if (_bannerQueue.isNotEmpty) {
          missionBanner.value = _bannerQueue.removeAt(0);
          _bannerTimer = GC.missionBannerDuration;
        } else {
          missionBanner.value = null;
        }
      }
    }

    // Time Attack 60s countdown during active play states
    final isActivePlay = state == GameState.aiming ||
        state == GameState.charging ||
        state == GameState.flying ||
        state == GameState.impact ||
        state == GameState.transitioning;
    if (isTimeAttack && isActivePlay) {
      _timeAttackElapsed += dt;
      final nextTime = (timeRemaining.value - dt).clamp(0.0, 999.0);
      timeRemaining.value = nextTime;
      if (nextTime <= 0.0) {
        timeScale = 1.0;
        _slowMoTimer = 0.0;
        _pendingGameOver = false;
        _pendingFastMissReset = false;
        _triggerGameOver();
        _applyCameraWithShake();
        return;
      }
    }

    // Update sky cycle blend and wind drift in real time
    bg.update(
      dt,
      score.value,
      wind: wind.value,
      mode: themeMode.value,
      isTimeAttack: isTimeAttack,
      timeAttackElapsed: _timeAttackElapsed,
    );

    final scaledDt = dt * timeScale;
    super.update(scaledDt);

    switch (state) {
      case GameState.menu:
      case GameState.aiming:
      case GameState.gameOver:
        break;

      case GameState.charging:
        final next = Ballistics.pingPong(
          power,
          powerDir,
          scaledDt,
          speed: target.config.powerSpeed,
        );
        power = next.power;
        powerDir = next.dir;
        final quarter = (power * 4.0).floor().clamp(0, 4);
        if (quarter != _lastPowerQuarter) {
          _lastPowerQuarter = quarter;
          _hapticSelection();
        }
        break;

      case GameState.flying:
        _updateFlightEffects(scaledDt);
        _checkSlowMoTrigger();
        _checkFlightCollisions();
        _updateFlightCamera(dt);
        break;

      case GameState.impact:
        if (activeDart?.dartState == DartState.stuckBoard) {
          _updateFlightCamera(dt);
        }
        _stateTimer -= dt;
        if (_stateTimer <= 0) {
          if (_pendingGameOver) {
            _pendingGameOver = false;
            _triggerGameOver();
          } else if (_pendingFastMissReset) {
            _pendingFastMissReset = false;
            _fastResetAfterMiss();
          } else {
            _beginTransition();
          }
        }
        break;

      case GameState.transitioning:
        _transElapsed += dt;
        final t = (_transElapsed / _currentTransitionDuration).clamp(0.0, 1.0);
        final e = _easeInOutCubic(t);
        _camBasePos.setValues(
          _transFromPos.x + (_aimCamCenter.x - _transFromPos.x) * e,
          _transFromPos.y + (_aimCamCenter.y - _transFromPos.y) * e,
        );
        camera.viewfinder.zoom =
            _transFromZoom + (_aimCamZoom - _transFromZoom) * e;
        if (t >= 1.0 && !target.isTransitioning) {
          _camBasePos = _aimCamCenter.clone();
          camera.viewfinder.zoom = _aimCamZoom;
          _spawnIdleDart();
          power = 0.0;
          powerDir = 1;
          _lastPowerQuarter = 0;
          state = GameState.aiming;
        }
        break;
    }

    _applyCameraWithShake();
  }

  void _updateFlightEffects(double scaledDt) {
    final dart = activeDart;
    if (dart == null || dart.dartState != DartState.flying) return;
    if (!fireMode.value) return;
    _fireTrailTimer += scaledDt;
    if (_fireTrailTimer >= 0.016) {
      _fireTrailTimer = 0.0;
      spawnFireTrail(world, dart.tailPosition);
    }
  }

  void _checkSlowMoTrigger() {
    if (_slowMoUsedThisThrow) return;
    final dart = activeDart;
    if (dart == null || dart.dartState != DartState.flying) return;

    final faceX = target.faceX;
    final distX = faceX - dart.position.x;
    if (distX > 0 && distX <= GC.slowMoTriggerDist) {
      final vel = dart.currentVelocity;
      if (vel.vx > 1.0) {
        final dtToFace = distX / vel.vx;
        final predY = dart.position.y - vel.vyUp * dtToFace;
        final zone = TargetComponent.classify(
          predY - target.centerY,
          target.config.bullRatio,
        );
        if (zone == HitZone.bull) {
          _slowMoUsedThisThrow = true;
          timeScale = GC.slowMoScale;
          _slowMoTimer = GC.slowMoDuration;
        }
      }
    }
  }

  void _updateFlightCamera(double rawDt) {
    final dart = activeDart;
    if (dart == null || size.x <= 0 || size.y <= 0) return;

    final denom = (target.faceX - GC.launchX).clamp(1.0, double.infinity);
    final p = ((dart.position.x - GC.launchX) / denom).clamp(0.0, 1.0);
    final s = p * p * (3.0 - 2.0 * p);

    final isPortrait = size.x < size.y * 0.85;
    final closeSpan = isPortrait ? 430.0 : 560.0;
    final closeZoom = math.max(_aimCamZoom * 1.45, size.x / closeSpan);
    final desiredZoom = _aimCamZoom + (closeZoom - _aimCamZoom) * s;

    final followX = dart.position.x + (target.faceX - dart.position.x) * 0.35;
    final desiredX = _aimCamCenter.x + (followX - _aimCamCenter.x) * s;

    final midY = (dart.position.y + target.centerY) / 2.0;
    var desiredY = _aimCamCenter.y + (midY - _aimCamCenter.y) * s;

    final visibleH = size.y / desiredZoom;
    if (dart.position.y < desiredY - 0.40 * visibleH) {
      desiredY = dart.position.y + 0.40 * visibleH;
    }

    final factor = 1.0 - math.exp(-6.0 * rawDt);
    _camBasePos.lerp(Vector2(desiredX, desiredY), factor);
    camera.viewfinder.zoom += (desiredZoom - camera.viewfinder.zoom) * factor;
  }

  void _applyCameraWithShake() {
    if (_shakeTimer > 0.0) {
      final decay = _shakeTimer / _shakeDuration;
      final ox = (_rng.nextDouble() * 2.0 - 1.0) * _shakeAmp * decay;
      final oy = (_rng.nextDouble() * 2.0 - 1.0) * _shakeAmp * decay;
      camera.viewfinder.position = _camBasePos + Vector2(ox, oy);
    } else {
      camera.viewfinder.position = _camBasePos.clone();
    }
  }

  void _triggerShake(double amplitude) {
    _shakeAmp = amplitude;
    _shakeTimer = _shakeDuration;
  }

  void _checkFlightCollisions() {
    final dart = activeDart;
    if (dart == null) return;
    final isFlying = dart.dartState == DartState.flying;
    final isBouncing = dart.dartState == DartState.bouncing;
    if (!isFlying && !isBouncing) return;

    final prev = dart.prevPosition;
    final curr = dart.position;

    if (isFlying) {
      // 1. Bonus ring pass-through check
      final ring = _ring;
      if (ring != null &&
          !ring.collected &&
          prev.x < ring.position.x &&
          curr.x >= ring.position.x) {
        final frac = (ring.position.x - prev.x) / (curr.x - prev.x);
        final crossY = prev.y + (curr.y - prev.y) * frac;
        if ((crossY - ring.centerY).abs() <= GC.ringRy * 0.8) {
          _ringPassed = true;
          ring.collect();
          spawnHitBurst(
            world,
            Vector2(ring.position.x, crossY),
            isBull: false,
            primaryColor: GC.goldColor,
          );
          AudioService.play(Sfx.ring);
          _handleMissionEvents(missions.onRingPassed());
        }
      }

      // 2. Moving barrier collision check
      final barrier = _barrier;
      if (barrier != null &&
          prev.x < barrier.frontX &&
          curr.x >= barrier.frontX) {
        final frac = (barrier.frontX - prev.x) / (curr.x - prev.x);
        final crossY = prev.y + (curr.y - prev.y) * frac;
        if ((crossY - barrier.centerY).abs() <= barrier.halfH + 4.0) {
          final hitPos = Vector2(barrier.frontX - 2.0, crossY);
          if (fireMode.value) {
            // Fire Mode pierces and shatters the barrier!
            barrier.shatter(world, hitPos);
            world.add(
              FloatingText(
                text: 'PIERCE!',
                position: hitPos + Vector2(0, -30),
                color: GC.goldColor,
                fontSize: 18.0,
              ),
            );
            _triggerShake(7.0);
            _hapticHeavy();
            AudioService.play(Sfx.shatter);
            _barrier = null;
            StorageService.recordBarrierShattered();
            _handleMissionEvents(missions.onBarrierShattered());
          } else {
            missions.onMiss();
            activeMissions.value = missions.active;
            dart.position.setFrom(hitPos);
            final vel = dart.currentVelocity;
            final spinSign = _rng.nextBool() ? 1.0 : -1.0;
            dart.startBounce(
              vx: -(0.3 * vel.vx.abs() + 60.0),
              vyDown: -(120.0 + _rng.nextDouble() * 80.0),
              spin: spinSign * (10.0 + _rng.nextDouble() * 6.0),
            );
            spawnSparks(world, hitPos);
            _triggerShake(8.0);
            _hapticMedium();
            AudioService.play(Sfx.clang);
            timeScale = 1.0;
            _slowMoTimer = 0.0;
            return;
          }
        }
      }

      // 3. Target board crossing check
      final faceX = target.faceX;
      if (prev.x < faceX && curr.x >= faceX) {
        final frac = (faceX - prev.x) / (curr.x - prev.x);
        final crossingY = prev.y + (curr.y - prev.y) * frac;
        final dy = crossingY - target.centerY;
        final zone = TargetComponent.classify(dy, target.config.bullRatio);
        if (zone != HitZone.miss) {
          final impactPos = Vector2(faceX + 4.0, crossingY);
          dart.stickToBoard(target: target, worldTip: impactPos);
          _onHit(zone, impactPos);
          return;
        }
      }
    }

    // 4. Ground & timeout checks (both flying and bouncing)
    if (curr.y >= 0.0) {
      dart.stickToGround(Vector2(curr.x, 0.0));
      missions.onMiss();
      activeMissions.value = missions.active;
      timeScale = 1.0;
      _slowMoTimer = 0.0;
      if (isTimeAttack) {
        combo.value = 0;
        fireMode.value = false;
        _pendingFastMissReset = true;
        _stateTimer = GC.timeAttackMissHold;
        state = GameState.impact;
      } else {
        _pendingGameOver = true;
        _stateTimer = GC.gameOverDelay;
        state = GameState.impact;
      }
      return;
    }

    final passMargin =
        isTimeAttack ? GC.timeAttackMissPassMargin : GC.missPassMargin;
    if (curr.x > target.position.x + passMargin ||
        dart.flightTime > GC.maxFlightTime) {
      missions.onMiss();
      activeMissions.value = missions.active;
      timeScale = 1.0;
      _slowMoTimer = 0.0;
      if (isTimeAttack) {
        combo.value = 0;
        fireMode.value = false;
        _fastResetAfterMiss();
      } else {
        _triggerGameOver();
      }
    }
  }

  void _onHit(HitZone zone, Vector2 impactPos) {
    // End slow-mo smoothly on hit
    timeScale = 1.0;
    _slowMoTimer = 0.0;

    int pts;
    int g;
    String label;
    Color textColor;

    switch (zone) {
      case HitZone.bull:
        combo.value += 1;
        pts = GC.bullPoints;
        g = GC.bullGold;
        label = '+3 BULLSEYE!';
        textColor = GC.goldColor;
        _hapticHeavy();
        AudioService.play(Sfx.thud);
        AudioService.play(Sfx.bullseye);
        _triggerShake(10.0);
        spawnHitBurst(world, impactPos, isBull: true);
        break;
      case HitZone.inner:
        combo.value = 0;
        pts = GC.innerPoints;
        g = GC.innerGold;
        label = '+2 GREAT';
        textColor = GC.dartColor;
        _hapticLight();
        AudioService.play(Sfx.thud);
        _triggerShake(6.0);
        spawnHitBurst(world, impactPos, isBull: false, primaryColor: GC.dartColor);
        break;
      case HitZone.outer:
        combo.value = 0;
        pts = GC.outerPoints;
        g = GC.outerGold;
        label = '+1 GOOD';
        textColor = GC.outerRingColor;
        _hapticLight();
        AudioService.play(Sfx.thud);
        _triggerShake(6.0);
        spawnHitBurst(
          world,
          impactPos,
          isBull: false,
          primaryColor: GC.outerRingColor,
        );
        break;
      case HitZone.miss:
        return;
    }

    fireMode.value = combo.value >= GC.fireModeComboThreshold;
    StorageService.recordHit(isBull: zone == HitZone.bull, combo: combo.value);
    final mult = fireMode.value ? 2 : 1;
    score.value += pts * mult;
    gold.value += g;
    StorageService.addGold(g);
    if (score.value > best.value) {
      best.value = score.value;
      isNewBest = true;
    }

    final displayLabel = fireMode.value ? '$label x2' : label;
    world.add(
      FloatingText(
        text: displayLabel,
        position: impactPos + Vector2(0, -28),
        color: textColor,
        fontSize: zone == HitZone.bull ? 24.0 : 18.0,
      ),
    );

    final passedRing = _ringPassed;
    if (passedRing) {
      gold.value += GC.ringBonusGold;
      StorageService.addGold(GC.ringBonusGold);
      world.add(
        FloatingText(
          text: '+${GC.ringBonusGold} GOLD',
          position: impactPos + Vector2(0, -56),
          color: GC.goldColor,
          fontSize: 16.0,
        ),
      );
      _ringPassed = false;
    }

    if (zone == HitZone.bull && isTimeAttack) {
      timeRemaining.value += GC.timeAttackBullBonus;
      world.add(
        FloatingText(
          text: '+2s',
          position: impactPos + Vector2(0, passedRing ? -82 : -56),
          color: const Color(0xFF4ADE80),
          fontSize: 20.0,
        ),
      );
    }

    _handleMissionEvents(
      missions.onBoardHit(
        zone: zone,
        windAccel: target.config.wind,
        combo: combo.value,
        runScore: score.value,
        mode: gameMode.value,
      ),
    );

    shotIndex += 1;
    _pendingGameOver = false;
    _pendingFastMissReset = false;
    _stateTimer =
        isTimeAttack ? GC.timeAttackImpactHold : GC.impactHoldDuration;
    state = GameState.impact;
  }

  void _fastResetAfterMiss() {
    activeDart?.removeFromParent();
    activeDart = null;
    _activeTrail?.removeFromParent();
    _activeTrail = null;
    _ringPassed = false;
    _ring?.resetCollected();

    _transFromPos = _camBasePos.clone();
    _transFromZoom = camera.viewfinder.zoom;
    _transElapsed = 0.0;
    _currentTransitionDuration = 0.22;
    _recomputeAimCamera();
    state = GameState.transitioning;
  }

  void _beginTransition() {
    activeDart?.removeFromParent();
    activeDart = null;
    _activeTrail?.removeFromParent();
    _activeTrail = null;

    _transFromPos = _camBasePos.clone();
    _transFromZoom = camera.viewfinder.zoom;
    _transElapsed = 0.0;
    _currentTransitionDuration = isTimeAttack
        ? GC.timeAttackTransitionDuration
        : GC.transitionDuration;

    final nextConfig = difficulty.configFor(shotIndex, _rng);
    target.moveTo(nextConfig, duration: _currentTransitionDuration);
    wind.value = nextConfig.wind;
    _applyObstaclePlan(
      difficulty.planObstacles(
        score: score.value,
        cfg: nextConfig,
        rng: _rng,
      ),
    );
    _recomputeAimCamera();
    state = GameState.transitioning;
  }

  void _triggerGameOver() {
    _hapticMedium();
    overlays.remove('tutorial');
    if (score.value > best.value) {
      best.value = score.value;
      isNewBest = true;
    }
    StorageService.saveBestFor(gameMode.value, score.value);
    overlays.add('gameOver');
    state = GameState.gameOver;
  }
}
