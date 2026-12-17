import 'package:material_ui/material_ui.dart';

import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/dart_game.dart';

/// In-game Pause modal with quick toggles, Resume, Restart, and Main Menu.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});

  final DartGame game;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: GC.bgColor.withValues(alpha: 0.78),
      child: SafeArea(
        child: Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: GC.dartColor.withValues(alpha: 0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'PAUSED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  game.isTimeAttack ? 'TIME ATTACK (60s)' : 'CLASSIC MODE',
                  style: TextStyle(
                    color: game.isTimeAttack ? GC.goldColor : GC.dartColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                // Quick Settings Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: game.soundMuted,
                      builder: (_, muted, _) => _ToggleChip(
                        icon: muted ? Icons.volume_off : Icons.volume_up,
                        label: muted ? 'MUTED' : 'SOUND',
                        active: !muted,
                        onTap: game.toggleSound,
                      ),
                    ),
                    const SizedBox(width: 10),
                    ValueListenableBuilder<bool>(
                      valueListenable: game.hapticEnabled,
                      builder: (_, enabled, _) => _ToggleChip(
                        icon: enabled ? Icons.vibration : Icons.mobile_off,
                        label: enabled ? 'HAPTIC' : 'OFF',
                        active: enabled,
                        onTap: game.toggleHaptic,
                      ),
                    ),
                    const SizedBox(width: 10),
                    ValueListenableBuilder<SkyThemeMode>(
                      valueListenable: game.themeMode,
                      builder: (_, mode, _) {
                        final (icon, label) = switch (mode) {
                          SkyThemeMode.auto => (Icons.brightness_auto, 'AUTO'),
                          SkyThemeMode.day => (Icons.light_mode, 'DAY'),
                          SkyThemeMode.night => (Icons.dark_mode, 'NIGHT'),
                        };
                        return _ToggleChip(
                          icon: icon,
                          label: label,
                          active: true,
                          accent: GC.goldColor,
                          onTap: game.cycleThemeMode,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: game.resumeGame,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GC.dartColor,
                      foregroundColor: GC.bgColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'RESUME',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton(
                    onPressed: game.startRun,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'RESTART',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: game.goToMenu,
                  child: Text(
                    'MAIN MENU',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.accent = GC.dartColor,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final color = active ? accent : Colors.white.withValues(alpha: 0.38);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: GC.bgColor.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
