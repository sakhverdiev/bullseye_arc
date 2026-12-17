import 'dart:math' as math;
import 'dart:ui';

import '../config/game_constants.dart';
import '../config/shop_items.dart';

/// Procedural canvas painter for all unlockable dart skins.
class DartSkinPainter {
  DartSkinPainter._();

  static void paint(
    Canvas canvas,
    DartStyle style, {
    required double length,
    required double height,
    bool fireMode = false,
    double time = 0.0,
  }) {
    final cy = height / 2.0;

    // Extra fiery golden aura under any style when Fire Mode is active
    if (fireMode) {
      canvas.drawLine(
        Offset(length * 0.08, cy),
        Offset(length * 0.96, cy),
        Paint()
          ..color = GC.goldColor.withValues(alpha: 0.55)
          ..strokeWidth = 8.0
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    switch (style) {
      case DartStyle.classicNeon:
        _paintClassicNeon(canvas, length, cy, fireMode);
        break;
      case DartStyle.ninjaKunai:
        _paintNinjaKunai(canvas, length, cy);
        break;
      case DartStyle.laserSpear:
        _paintLaserSpear(canvas, length, cy, time);
        break;
      case DartStyle.paperPlane:
        _paintPaperPlane(canvas, length, cy);
        break;
      case DartStyle.goldenArrow:
        _paintGoldenArrow(canvas, length, cy);
        break;
    }
  }

  static void _paintClassicNeon(
    Canvas canvas,
    double len,
    double cy,
    bool fireMode,
  ) {
    final primaryColor = fireMode ? GC.goldColor : GC.dartColor;

    // Outer neon glow
    canvas.drawLine(
      Offset(10, cy),
      Offset(len - 4, cy),
      Paint()
        ..color = primaryColor.withValues(alpha: 0.45)
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Tail fins
    final finPaint = Paint()
      ..color = fireMode ? GC.bullColor : const Color(0xFF0284C7)
      ..style = PaintingStyle.fill;
    final topFin = Path()
      ..moveTo(0, cy - 7)
      ..lineTo(18, cy - 2)
      ..lineTo(14, cy)
      ..lineTo(3, cy)
      ..close();
    final bottomFin = Path()
      ..moveTo(0, cy + 7)
      ..lineTo(18, cy + 2)
      ..lineTo(14, cy)
      ..lineTo(3, cy)
      ..close();
    canvas.drawPath(topFin, finPaint);
    canvas.drawPath(bottomFin, finPaint);

    // Main shaft
    canvas.drawLine(
      Offset(8, cy),
      Offset(len - 8, cy),
      Paint()
        ..color = primaryColor
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // Bright tip
    final tipPath = Path()
      ..moveTo(len, cy)
      ..lineTo(len - 12, cy - 3.0)
      ..lineTo(len - 12, cy + 3.0)
      ..close();
    canvas.drawPath(tipPath, Paint()..color = const Color(0xFFF8FAFC));
  }

  static void _paintNinjaKunai(Canvas canvas, double len, double cy) {
    // Faint red glow
    canvas.drawLine(
      Offset(len * 0.15, cy),
      Offset(len * 0.95, cy),
      Paint()
        ..color = const Color(0xFFEF4444).withValues(alpha: 0.30)
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Short red ribbon behind ring pommel
    final ribbonPaint = Paint()..color = const Color(0xFFEF4444);
    final r1 = Path()
      ..moveTo(len * 0.06, cy)
      ..lineTo(0, cy - 5.5)
      ..lineTo(len * 0.02, cy - 1.0)
      ..close();
    final r2 = Path()
      ..moveTo(len * 0.06, cy)
      ..lineTo(0, cy + 5.5)
      ..lineTo(len * 0.02, cy + 1.0)
      ..close();
    canvas.drawPath(r1, ribbonPaint);
    canvas.drawPath(r2, ribbonPaint);

    // Ring pommel
    canvas.drawCircle(
      Offset(len * 0.10, cy),
      5.0,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Handle (0.20L .. 0.57L)
    final handleStart = len * 0.20;
    final handleEnd = len * 0.57;
    canvas.drawLine(
      Offset(handleStart, cy),
      Offset(handleEnd, cy),
      Paint()
        ..color = const Color(0xFF1F2937)
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );

    // 4 diagonal red wrap lines on handle
    final wrapPaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..strokeWidth = 1.4;
    for (var i = 0; i < 4; i++) {
      final wx = handleStart + (handleEnd - handleStart) * ((i + 0.5) / 4.0);
      canvas.drawLine(Offset(wx - 2.0, cy - 2.2), Offset(wx + 2.0, cy + 2.2), wrapPaint);
    }

    // Leaf/diamond kunai blade (0.57L .. L)
    final bladeMidX = len * 0.72;
    final blade = Path()
      ..moveTo(handleEnd, cy)
      ..lineTo(bladeMidX, cy - 4.5)
      ..lineTo(len, cy)
      ..lineTo(bladeMidX, cy + 4.5)
      ..close();
    canvas.drawPath(blade, Paint()..color = const Color(0xFFCBD5E1));

    // Crisp 1 px white edge highlight
    canvas.drawLine(
      Offset(bladeMidX, cy - 3.6),
      Offset(len - 1.0, cy),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9)
        ..strokeWidth = 1.0,
    );
  }

  static void _paintLaserSpear(
    Canvas canvas,
    double len,
    double cy,
    double time,
  ) {
    final pulse = 0.5 + 0.2 * math.sin(time * 10.0);

    // Pulsing magenta energy glow
    canvas.drawLine(
      Offset(len * 0.08, cy),
      Offset(len * 0.96, cy),
      Paint()
        ..color = const Color(0xFFE879F9).withValues(alpha: pulse)
        ..strokeWidth = 8.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Two small emitter fins at the tail
    final emitterPaint = Paint()..color = const Color(0xFFA855F7);
    final topFin = Path()
      ..moveTo(len * 0.04, cy - 6.0)
      ..lineTo(len * 0.22, cy - 2.0)
      ..lineTo(len * 0.14, cy)
      ..lineTo(len * 0.02, cy)
      ..close();
    final botFin = Path()
      ..moveTo(len * 0.04, cy + 6.0)
      ..lineTo(len * 0.22, cy + 2.0)
      ..lineTo(len * 0.14, cy)
      ..lineTo(len * 0.02, cy)
      ..close();
    canvas.drawPath(topFin, emitterPaint);
    canvas.drawPath(botFin, emitterPaint);

    // White laser core line
    canvas.drawLine(
      Offset(len * 0.08, cy),
      Offset(len * 0.88, cy),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Long energy tip triangle (0.80L .. L)
    final tip = Path()
      ..moveTo(len, cy)
      ..lineTo(len * 0.80, cy - 3.6)
      ..lineTo(len * 0.80, cy + 3.6)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xFFF0ABFC));
  }

  static void _paintPaperPlane(Canvas canvas, double len, double cy) {
    // Soft cyan/white glow so paper plane pops on both day and night skies
    canvas.drawLine(
      Offset(len * 0.14, cy),
      Offset(len * 0.96, cy),
      Paint()
        ..color = GC.dartColor.withValues(alpha: 0.35)
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Lower shaded keel fold
    final keel = Path()
      ..moveTo(len, cy)
      ..lineTo(len * 0.22, cy - 0.5)
      ..lineTo(len * 0.16, cy + 5.5)
      ..close();
    canvas.drawPath(keel, Paint()..color = const Color(0xFF60A5FA));

    // Upper folded crisp white wing
    final wing = Path()
      ..moveTo(len, cy)
      ..lineTo(len * 0.06, cy - 7.5)
      ..lineTo(len * 0.22, cy - 0.5)
      ..close();
    canvas.drawPath(wing, Paint()..color = const Color(0xFFF8FAFC));

    // Inner crease shadow triangle
    final crease = Path()
      ..moveTo(len, cy)
      ..lineTo(len * 0.17, cy - 2.4)
      ..lineTo(len * 0.22, cy - 0.5)
      ..close();
    canvas.drawPath(crease, Paint()..color = const Color(0xFFCBD5E1));

    // Crisp sky-blue edge outline for daylight contrast
    canvas.drawPath(
      wing,
      Paint()
        ..color = const Color(0xFF0284C7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  static void _paintGoldenArrow(Canvas canvas, double len, double cy) {
    // Golden glow
    canvas.drawLine(
      Offset(len * 0.12, cy),
      Offset(len * 0.96, cy),
      Paint()
        ..color = GC.goldColor.withValues(alpha: 0.40)
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Feather fletchings (white & red)
    final whiteFeather = Path()
      ..moveTo(0, cy - 6.5)
      ..lineTo(len * 0.24, cy - 1.8)
      ..lineTo(len * 0.18, cy)
      ..lineTo(len * 0.03, cy)
      ..close();
    final redFeather = Path()
      ..moveTo(0, cy + 6.5)
      ..lineTo(len * 0.24, cy + 1.8)
      ..lineTo(len * 0.18, cy)
      ..lineTo(len * 0.03, cy)
      ..close();
    canvas.drawPath(whiteFeather, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawPath(redFeather, Paint()..color = GC.bullColor);

    // Shaft (#A16207) + gold highlight
    canvas.drawLine(
      Offset(len * 0.08, cy),
      Offset(len * 0.84, cy),
      Paint()
        ..color = const Color(0xFFA16207)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(len * 0.10, cy - 0.8),
      Offset(len * 0.82, cy - 0.8),
      Paint()
        ..color = GC.goldColor
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );

    // Metallic gold broadhead triangle (0.82L .. L, half-width 5)
    final head = Path()
      ..moveTo(len, cy)
      ..lineTo(len * 0.82, cy - 5.0)
      ..lineTo(len * 0.86, cy)
      ..lineTo(len * 0.82, cy + 5.0)
      ..close();
    canvas.drawPath(head, Paint()..color = GC.goldColor);
  }
}
