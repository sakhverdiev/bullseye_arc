import 'package:material_ui/material_ui.dart';

import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/dart_game.dart';
import '../game/mission_manager.dart';

/// In-game HUD showing score, best, combo, fire mode, gold, wind, and quick toggles.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final DartGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Stack(
          children: [
            // Top-left: Score, Best, Combo & Fire Mode
            IgnorePointer(
              child: Align(
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: game.score,
                      builder: (_, score, _) => Text(
                        '$score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          letterSpacing: 1.0,
                          shadows: [
                            Shadow(
                              color: Color(0x99000000),
                              blurRadius: 6,
                            ),
                            Shadow(
                              color: GC.dartColor,
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    ValueListenableBuilder<int>(
                      valueListenable: game.best,
                      builder: (_, best, _) => Text(
                        'BEST $best',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          shadows: const [
                            Shadow(
                              color: Color(0x99000000),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<int>(
                      valueListenable: game.combo,
                      builder: (_, combo, _) {
                        if (combo < 1) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: GC.dartColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: GC.dartColor.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            'COMBO x$combo',
                            style: const TextStyle(
                              color: GC.dartColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    ValueListenableBuilder<bool>(
                      valueListenable: game.fireMode,
                      builder: (_, isFire, _) {
                        if (!isFire) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [GC.bullColor, GC.goldColor],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: GC.goldColor.withValues(alpha: 0.45),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_fire_department,
                                color: GC.bgColor,
                                size: 15,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'FIRE MODE x2',
                                style: TextStyle(
                                  color: GC.bgColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Top-center: Mission Complete banner + Time Attack timer + Wind indicator
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<MissionBannerEvent?>(
                      valueListenable: game.missionBanner,
                      builder: (_, banner, _) => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) => SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, -0.5),
                            end: Offset.zero,
                          ).animate(anim),
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: banner == null
                            ? const SizedBox.shrink(key: ValueKey('empty'))
                            : Container(
                                key: ValueKey(banner.title),
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: GC.goldColor,
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          GC.goldColor.withValues(alpha: 0.35),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'MISSION COMPLETE! +${banner.reward} GOLD',
                                      style: const TextStyle(
                                        color: GC.goldColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      banner.title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    ValueListenableBuilder<GameMode>(
                      valueListenable: game.gameMode,
                      builder: (_, mode, _) {
                        if (mode != GameMode.timeAttack) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: ValueListenableBuilder<double>(
                            valueListenable: game.timeRemaining,
                            builder: (_, sec, _) {
                              final urgent = sec <= 10.0;
                              final accent = urgent ? GC.bullColor : GC.goldColor;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E293B)
                                      .withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.75),
                                    width: urgent ? 1.8 : 1.2,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.timer_outlined,
                                      color: accent,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${sec.toStringAsFixed(1)}s',
                                      style: TextStyle(
                                        color: urgent ? GC.bullColor : Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                    ValueListenableBuilder<double>(
                      valueListenable: game.wind,
                      builder: (_, windVal, _) {
                        if (windVal.abs() < 0.01) return const SizedBox.shrink();
                        final strength =
                            (windVal.abs() / 30.0).toStringAsFixed(1);
                        final isRight = windVal > 0;
                        final iconScale =
                            (0.9 + (windVal.abs() / 150.0) * 0.55)
                                .clamp(0.9, 1.45);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: GC.dartColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Transform.scale(
                                scale: iconScale,
                                child: Icon(
                                  isRight
                                      ? Icons.arrow_forward
                                      : Icons.arrow_back,
                                  color: GC.dartColor,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'WIND $strength',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Top-right: Gold counter + interactive quick theme toggle
            Align(
              alignment: Alignment.topRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  IgnorePointer(
                    child: ValueListenableBuilder<int>(
                      valueListenable: game.gold,
                      builder: (_, goldVal, _) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B).withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: GC.goldColor.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: const BoxDecoration(
                                color: GC.goldColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$goldVal',
                              style: const TextStyle(
                                color: GC.goldColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => game.ignorePointer(e.pointer),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B).withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: GC.dartColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder<bool>(
                            valueListenable: game.soundMuted,
                            builder: (_, muted, _) => IconButton(
                              onPressed: game.toggleSound,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                muted ? Icons.volume_off : Icons.volume_up,
                                color: muted
                                    ? Colors.white.withValues(alpha: 0.4)
                                    : GC.dartColor,
                                size: 17,
                              ),
                              tooltip: muted ? 'Sound Off' : 'Sound On',
                            ),
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: game.hapticEnabled,
                            builder: (_, enabled, _) => IconButton(
                              onPressed: game.toggleHaptic,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                enabled ? Icons.vibration : Icons.mobile_off,
                                color: enabled
                                    ? GC.dartColor
                                    : Colors.white.withValues(alpha: 0.4),
                                size: 17,
                              ),
                              tooltip: enabled ? 'Haptics On' : 'Haptics Off',
                            ),
                          ),
                          ValueListenableBuilder<SkyThemeMode>(
                            valueListenable: game.themeMode,
                            builder: (_, mode, _) {
                              final icon = switch (mode) {
                                SkyThemeMode.auto => Icons.brightness_auto,
                                SkyThemeMode.day => Icons.light_mode,
                                SkyThemeMode.night => Icons.dark_mode,
                              };
                              return IconButton(
                                onPressed: game.cycleThemeMode,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(icon, color: GC.goldColor, size: 17),
                                tooltip: 'Sky Theme',
                              );
                            },
                          ),
                          IconButton(
                            onPressed: game.pauseGame,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.pause_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                            tooltip: 'Pause',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
