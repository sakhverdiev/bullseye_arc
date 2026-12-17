import 'package:bullseye_arc/game/ballistics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Ballistics', () {
    test('offsetAt t = 0 is zero', () {
      final offset = Ballistics.offsetAt(900, 50, 0);
      expect(offset.dx, 0.0);
      expect(offset.dyUp, 0.0);
    });

    test('timeToReachDx agrees with offsetAt within 1e-6', () {
      for (final wind in [-120.0, -40.0, 0.0, 60.0, 150.0]) {
        const v0 = 1000.0;
        const targetDx = 520.0;
        final t = Ballistics.timeToReachDx(v0, wind, targetDx);
        expect(t, isNotNull);
        final offset = Ballistics.offsetAt(v0, wind, t!);
        expect((offset.dx - targetDx).abs(), lessThan(1e-6));
      }
    });

    test('timeToReachDx returns null for unreachable strong headwind', () {
      final t = Ballistics.timeToReachDx(560.0, -500.0, 700.0);
      expect(t, isNull);
    });

    test('pingPong bounces cleanly at 0 and 1', () {
      var res = Ballistics.pingPong(0.9, 1, 0.25, speed: 1.0);
      expect(res.power, closeTo(0.85, 1e-9));
      expect(res.dir, -1);

      res = Ballistics.pingPong(0.1, -1, 0.25, speed: 1.0);
      expect(res.power, closeTo(0.15, 1e-9));
      expect(res.dir, 1);
    });
  });
}
