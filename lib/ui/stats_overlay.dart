import 'package:material_ui/material_ui.dart';

import '../config/game_constants.dart';
import '../config/shop_items.dart';
import '../game/dart_game.dart';
import '../services/storage_service.dart';

/// Lifetime performance statistics screen.
class StatsOverlay extends StatelessWidget {
  const StatsOverlay({super.key, required this.game});

  final DartGame game;

  @override
  Widget build(BuildContext context) {
    final throws = StorageService.totalThrows;
    final hits = StorageService.totalHits;
    final bulls = StorageService.totalBullseyes;
    final accuracy = throws == 0 ? 0 : (hits * 100 / throws).round();
    final bullRate = throws == 0 ? 0 : (bulls * 100 / throws).round();

    final items = [
      (
        'CLASSIC BEST',
        '${StorageService.bestScoreFor(GameMode.classic)}',
        GC.dartColor,
      ),
      (
        'TIME ATTACK BEST',
        '${StorageService.bestScoreFor(GameMode.timeAttack)}',
        GC.goldColor,
      ),
      ('HIT ACCURACY', '$accuracy%', const Color(0xFF4ADE80)),
      ('BULLSEYE RATE', '$bullRate%', GC.bullColor),
      ('TOTAL BULLSEYES', '$bulls', GC.goldColor),
      ('LONGEST COMBO', 'x${StorageService.longestCombo}', GC.dartColor),
      (
        'BARRIERS SHATTERED',
        '${StorageService.barriersShattered}',
        GC.barrierColor,
      ),
      ('GAMES PLAYED', '${StorageService.gamesPlayed}', Colors.white),
    ];

    return Container(
      color: GC.bgColor.withValues(alpha: 0.94),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: game.closeStats,
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'STATS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.45,
                  children: items
                      .map(
                        (e) => Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: e.$3.withValues(alpha: 0.38),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                e.$2,
                                style: TextStyle(
                                  color: e.$3,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                e.$1,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
