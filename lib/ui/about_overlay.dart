import 'package:material_ui/material_ui.dart';

import '../config/game_constants.dart';
import '../game/dart_game.dart';

/// Privacy & About modal with local-only data statement and two-step data reset.
class AboutOverlay extends StatefulWidget {
  const AboutOverlay({super.key, required this.game});

  final DartGame game;

  @override
  State<AboutOverlay> createState() => _AboutOverlayState();
}

class _AboutOverlayState extends State<AboutOverlay> {
  bool _confirmReset = false;

  Future<void> _handleReset() async {
    if (!_confirmReset) {
      setState(() => _confirmReset = true);
      return;
    }
    await widget.game.resetAllData();
    if (!mounted) return;
    widget.game.closeAbout();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: GC.bgColor.withValues(alpha: 0.8),
      child: SafeArea(
        child: Center(
          child: Container(
            width: 310,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: GC.dartColor.withValues(alpha: 0.45),
                width: 1.4,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'BULLSEYE ARC',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  GC.appVersionLabel,
                  style: TextStyle(
                    color: GC.dartColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '100% Offline • Zero personal data collected.\n\n'
                  'Your high scores, gold, unlocked items, missions, and '
                  'settings are stored solely on your device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: widget.game.closeAbout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GC.dartColor,
                      foregroundColor: GC.bgColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'CLOSE',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _handleReset,
                  child: Text(
                    _confirmReset ? 'TAP AGAIN TO CONFIRM RESET' : 'RESET PROGRESS',
                    style: TextStyle(
                      color: _confirmReset
                          ? GC.bullColor
                          : Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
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
