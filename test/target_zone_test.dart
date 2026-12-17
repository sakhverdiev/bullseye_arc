import 'package:bullseye_arc/components/target_component.dart';
import 'package:bullseye_arc/config/game_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TargetComponent.classify', () {
    const halfH = GC.boardHalfHeight;

    test('standard bullRatio boundaries', () {
      expect(
        TargetComponent.classify(0.14 * halfH, GC.bullRatioBase),
        HitZone.bull,
      );
      expect(
        TargetComponent.classify(0.16 * halfH, GC.bullRatioBase),
        HitZone.inner,
      );
      expect(
        TargetComponent.classify(0.59 * halfH, GC.bullRatioBase),
        HitZone.inner,
      );
      expect(
        TargetComponent.classify(0.61 * halfH, GC.bullRatioBase),
        HitZone.outer,
      );
      expect(
        TargetComponent.classify(1.01 * halfH, GC.bullRatioBase),
        HitZone.miss,
      );
      // Symmetric for negative dy
      expect(
        TargetComponent.classify(-0.14 * halfH, GC.bullRatioBase),
        HitZone.bull,
      );
      expect(
        TargetComponent.classify(-1.01 * halfH, GC.bullRatioBase),
        HitZone.miss,
      );
    });

    test('hard bullRatio (0.1275) narrows bullseye', () {
      expect(
        TargetComponent.classify(0.13 * halfH, GC.bullRatioHard),
        HitZone.inner,
      );
      expect(
        TargetComponent.classify(0.12 * halfH, GC.bullRatioHard),
        HitZone.bull,
      );
    });
  });
}
