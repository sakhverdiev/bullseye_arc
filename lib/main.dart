import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'config/game_constants.dart';
import 'game/dart_game.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';
import 'ui/about_overlay.dart';
import 'ui/game_over_overlay.dart';
import 'ui/hud_overlay.dart';
import 'ui/menu_overlay.dart';
import 'ui/pause_overlay.dart';
import 'ui/shop_overlay.dart';
import 'ui/stats_overlay.dart';
import 'ui/tutorial_hint_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await StorageService.init();
  await AudioService.init();
  runApp(const BullseyeArcApp());
}

class BullseyeArcApp extends StatefulWidget {
  const BullseyeArcApp({super.key});

  @override
  State<BullseyeArcApp> createState() => _BullseyeArcAppState();
}

class _BullseyeArcAppState extends State<BullseyeArcApp>
    with WidgetsBindingObserver {
  late final DartGame _game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = DartGame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _game.pauseFromLifecycle();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bullseye Arc',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: GC.bgColor,
      ),
      home: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            _game.handleBackNavigation();
          }
        },
        child: Scaffold(
          body: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _game.onPress(e.pointer),
            onPointerUp: (e) => _game.onRelease(e.pointer),
            onPointerCancel: (e) => _game.onRelease(e.pointer),
            child: GameWidget<DartGame>(
              game: _game,
              overlayBuilderMap: {
                'menu': (_, game) => MenuOverlay(game: game),
                'hud': (_, game) => HudOverlay(game: game),
                'pause': (_, game) => PauseOverlay(game: game),
                'gameOver': (_, game) => GameOverOverlay(game: game),
                'shop': (_, game) => ShopOverlay(game: game),
                'stats': (_, game) => StatsOverlay(game: game),
                'about': (_, game) => AboutOverlay(game: game),
                'tutorial': (_, game) => TutorialHintOverlay(game: game),
              },
              initialActiveOverlays: const ['menu'],
            ),
          ),
        ),
      ),
    );
  }
}
