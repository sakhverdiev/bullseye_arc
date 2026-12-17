import 'package:material_ui/material_ui.dart';

import '../config/game_constants.dart';
import '../game/dart_game.dart';
import '../services/ad_service_stub.dart';

/// Game Over summary with Play Again and one-time rewarded Continue.
class GameOverOverlay extends StatefulWidget {
  const GameOverOverlay({super.key, required this.game});

  final DartGame game;

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay> {
  bool _loadingAd = false;

  Future<void> _handleAdContinue() async {
    if (_loadingAd) return;
    setState(() => _loadingAd = true);
    final rewarded = await AdService.instance.showRewardedContinueAd();
    if (!mounted) return;
    setState(() => _loadingAd = false);
    if (rewarded) {
      widget.game.continueRun();
    }
  }

  Future<void> _handleGoldContinue() async {
    if (_loadingAd) return;
    await widget.game.continueWithGold();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;

    return Container(
      color: GC.bgColor.withValues(alpha: 0.78),
      child: SafeArea(
        child: Center(
          child: Container(
            width: 310,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: GC.bullColor.withValues(alpha: 0.55),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  game.isTimeAttack ? "TIME'S UP!" : 'GAME OVER',
                  style: const TextStyle(
                    color: GC.bullColor,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  game.isTimeAttack ? 'TIME ATTACK (60s)' : 'CLASSIC MODE',
                  style: TextStyle(
                    color: game.isTimeAttack
                        ? GC.goldColor.withValues(alpha: 0.9)
                        : GC.dartColor.withValues(alpha: 0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                ValueListenableBuilder<int>(
                  valueListenable: game.score,
                  builder: (_, score, _) => Text(
                    '$score',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (game.isNewBest)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: GC.goldColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'NEW BEST!',
                      style: TextStyle(
                        color: GC.bgColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: game.best,
                      builder: (_, best, _) => Text(
                        'BEST $best',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    ValueListenableBuilder<int>(
                      valueListenable: game.gold,
                      builder: (_, gold, _) => Text(
                        '$gold GOLD',
                        style: const TextStyle(
                          color: GC.goldColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (!game.continueUsed)
                  ValueListenableBuilder<int>(
                    valueListenable: game.gold,
                    builder: (_, goldVal, _) {
                      final canPay = goldVal >= GC.continueGoldCost;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed:
                                (_loadingAd || !canPay) ? null : _handleGoldContinue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GC.goldColor,
                              foregroundColor: GC.bgColor,
                              disabledBackgroundColor:
                                  Colors.white.withValues(alpha: 0.10),
                              disabledForegroundColor:
                                  Colors.white.withValues(alpha: 0.38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              game.isTimeAttack
                                  ? 'CONTINUE +15s (${GC.continueGoldCost} GOLD)'
                                  : 'CONTINUE (${GC.continueGoldCost} GOLD)',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                if (!game.continueUsed && AdService.instance.isRewardedReady)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _loadingAd ? null : _handleAdContinue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GC.goldColor,
                          foregroundColor: GC.bgColor,
                          disabledBackgroundColor: GC.goldColor.withValues(
                            alpha: 0.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _loadingAd
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: GC.bgColor,
                                ),
                              )
                            : Text(
                                game.isTimeAttack
                                    ? 'CONTINUE +15s (Watch Ad)'
                                    : 'CONTINUE (Watch Ad)',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _loadingAd ? null : game.startRun,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GC.dartColor,
                      foregroundColor: GC.bgColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'PLAY AGAIN',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: OutlinedButton(
                          onPressed: _loadingAd
                              ? null
                              : () => game.openShop(from: 'gameOver'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GC.goldColor,
                            side: BorderSide(
                              color: GC.goldColor.withValues(alpha: 0.8),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'SHOP',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: TextButton(
                          onPressed: _loadingAd ? null : game.goToMenu,
                          child: Text(
                            'MENU',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
