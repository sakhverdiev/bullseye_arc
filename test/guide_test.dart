import 'dart:math' as math;

import 'package:bullseye_arc/game/ballistics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Ballistics.guidePoints', () {
    test('returns 6 points with strictly increasing dx and accurate arc length', () {
      const worldLen = 140.0;
      final pts = Ballistics.guidePoints(1100.0, 0.0, worldLen, 6);
      expect(pts.length, 6);

      var prevDx = 0.0;
      var prevDy = 0.0;
      var totalLen = 0.0;
      for (final p in pts) {
        expect(p.dx, greaterThan(prevDx));
        final segDx = p.dx - prevDx;
        final segDy = p.dyUp - prevDy;
        totalLen += math.sqrt(segDx * segDx + segDy * segDy);
        prevDx = p.dx;
        prevDy = p.dyUp;
      }

      expect((totalLen - worldLen).abs() / worldLen, lessThan(0.05));
    });

    test('longer worldLength yields a farther last point', () {
      final shortPts = Ballistics.guidePoints(900.0, -40.0, 90.0, 6);
      final longPts = Ballistics.guidePoints(1600.0, -40.0, 180.0, 6);
      expect(shortPts.length, 6);
      expect(longPts.length, 6);
      expect(longPts.last.dx, greaterThan(shortPts.last.dx));
    });
  });
}
