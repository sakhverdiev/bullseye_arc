import 'package:material_ui/material_ui.dart';

import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/dart_game.dart';
import '../game/mission_manager.dart';
import '../services/storage_service.dart';

/// Title screen overlay rendered above the live game scene.
class MenuOverlay extends StatefulWidget {
  const MenuOverlay({super.key, required this.game});

  final DartGame game;

  @override
  State<MenuOverlay> createState() => _MenuOverlayState();
}

class _MenuOverlayState extends State<MenuOverlay> {
  Future<void> _claimDaily() async {
    final amount = await widget.game.claimDailyReward();
    if (amount > 0 && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final canClaimDaily = StorageService.canClaimDailyReward();
    final dailyDay = StorageService.nextDailyStreakIndex() + 1;
    final dailyReward = StorageService.nextDailyRewardAmount();

    return Container(
      color: GC.bgColor.withValues(alpha: 0.56),
      child: SafeArea(
        child: Stack(
          children: [
            // Top-left Info / Privacy button
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, left: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: IconButton(
                    onPressed: game.openAbout,
                    constraints: const BoxConstraints(
                      minWidth: 38,
                      minHeight: 38,
                    ),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white.withValues(alpha: 0.85),
                      size: 20,
                    ),
                    tooltip: 'About & Privacy',
                  ),
                ),
              ),
            ),

            // Top-right utility bar: Sound, Haptic, and Theme (AUTO / DAY / NIGHT)
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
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
                      ValueListenableBuilder<bool>(
                        valueListenable: game.soundMuted,
                        builder: (_, muted, _) => IconButton(
                          onPressed: game.toggleSound,
                          constraints: const BoxConstraints(
                            minWidth: 34,
                            minHeight: 34,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            muted ? Icons.volume_off : Icons.volume_up,
                            color: muted
                                ? Colors.white.withValues(alpha: 0.4)
                                : GC.dartColor,
                            size: 20,
                          ),
                          tooltip: muted ? 'Sound Off' : 'Sound On',
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: game.hapticEnabled,
                        builder: (_, enabled, _) => IconButton(
                          onPressed: game.toggleHaptic,
                          constraints: const BoxConstraints(
                            minWidth: 34,
                            minHeight: 34,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            enabled ? Icons.vibration : Icons.mobile_off,
                            color: enabled
                                ? GC.dartColor
                                : Colors.white.withValues(alpha: 0.4),
                            size: 20,
                          ),
                          tooltip: enabled ? 'Haptics On' : 'Haptics Off',
                        ),
                      ),
                      ValueListenableBuilder<SkyThemeMode>(
                        valueListenable: game.themeMode,
                        builder: (_, mode, _) {
                          final (icon, label) = switch (mode) {
                            SkyThemeMode.auto => (
                              Icons.brightness_auto,
                              'AUTO',
                            ),
                            SkyThemeMode.day => (Icons.light_mode, 'DAY'),
                            SkyThemeMode.night => (Icons.dark_mode, 'NIGHT'),
                          };
                          return IconButton(
                            onPressed: game.cycleThemeMode,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(icon, color: GC.goldColor, size: 20),
                            tooltip: 'Sky Theme: $label',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Center title, stats, mode selector, PLAY, SHOP/STATS, DAILY & MISSIONS
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 62, 24, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'BULLSEYE ARC',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.0,
                          shadows: [
                            Shadow(color: GC.dartColor, blurRadius: 20),
                            Shadow(color: GC.dartColor, blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder<int>(
                            valueListenable: game.best,
                            builder: (_, best, _) => _StatChip(
                              label: 'BEST $best',
                              color: GC.dartColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          ValueListenableBuilder<int>(
                            valueListenable: game.gold,
                            builder: (_, gold, _) => _StatChip(
                              label: '$gold GOLD',
                              color: GC.goldColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Mode selector: CLASSIC vs TIME ATTACK (60s)
                      ValueListenableBuilder<GameMode>(
                        valueListenable: game.gameMode,
                        builder: (_, mode, _) => Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B).withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ModePill(
                                label: 'CLASSIC',
                                selected: mode == GameMode.classic,
                                accent: GC.dartColor,
                                onTap: () => game.setGameMode(GameMode.classic),
                              ),
                              const SizedBox(width: 4),
                              _ModePill(
                                label: 'TIME ATTACK 60s',
                                selected: mode == GameMode.timeAttack,
                                accent: GC.goldColor,
                                onTap: () =>
                                    game.setGameMode(GameMode.timeAttack),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 220,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: game.startRun,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: GC.dartColor,
                            foregroundColor: GC.bgColor,
                            elevation: 10,
                            shadowColor: GC.dartColor.withValues(alpha: 0.6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text(
                            'PLAY',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: 220,
                        height: 44,
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: game.openShop,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: GC.goldColor,
                                  side: const BorderSide(
                                    color: GC.goldColor,
                                    width: 1.6,
                                  ),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'SHOP',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: game.openStats,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: GC.dartColor,
                                  side: BorderSide(
                                    color: GC.dartColor.withValues(alpha: 0.75),
                                    width: 1.6,
                                  ),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  'STATS',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canClaimDaily) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: ElevatedButton(
                            onPressed: _claimDaily,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GC.goldColor,
                              foregroundColor: GC.bgColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'DAILY BONUS: +$dailyReward GOLD (DAY $dailyDay)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      ValueListenableBuilder<List<ActiveMission>>(
                        valueListenable: game.activeMissions,
                        builder: (_, missions, _) {
                          if (missions.isEmpty) return const SizedBox.shrink();
                          return _MissionsCard(missions: missions);
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Hold to charge • Release to throw',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionsCard extends StatelessWidget {
  const _MissionsCard({required this.missions});

  final List<ActiveMission> missions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: GC.goldColor, size: 15),
              const SizedBox(width: 6),
              Text(
                'MISSIONS',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              const Text(
                '+50 GOLD EACH',
                style: TextStyle(
                  color: GC.goldColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < missions.length; i++) ...[
            if (i > 0) const SizedBox(height: 7),
            _MissionRow(mission: missions[i]),
          ],
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({required this.mission});

  final ActiveMission mission;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                mission.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${mission.progress}/${mission.target}',
              style: const TextStyle(
                color: GC.dartColor,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: mission.fraction,
            minHeight: 4,
            backgroundColor: Colors.white.withValues(alpha: 0.12),
            valueColor: const AlwaysStoppedAnimation<Color>(GC.goldColor),
          ),
        ),
      ],
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? GC.bgColor : Colors.white.withValues(alpha: 0.78),
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}
