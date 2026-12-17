import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart'
    show FontWeight, TextPainter, TextSpan, TextStyle;

import '../config/game_constants.dart';
import '../game/dart_game.dart';

/// Curved power gauge projected in screen space right below/beside the dart.
class PowerBarComponent extends Component with HasGameReference<DartGame> {
  static const double _radius = 46.0;
  static const double _strokeWidth = 7.0;
  static const double _startAngle = 160.0 * math.pi / 180.0;
  static const double _maxSweep = -140.0 * math.pi / 180.0;
  static const double _edgePadding = 52.0;

  @override
  void render(Canvas canvas) {
    final state = game.state;
    if (state != GameState.aiming && state != GameState.charging) {
      return;
    }
    if (game.size.x <= 0 || game.size.y <= 0) return;

    // Project launch point (GC.launchX, -GC.launchHeight) to viewport pixels.
    final camPos = game.camera.viewfinder.position;
    final zoom = game.camera.viewfinder.zoom;
    final rawX = (GC.launchX - camPos.x) * zoom + game.size.x / 2.0;
    final rawY = (-GC.launchHeight - camPos.y) * zoom + game.size.y / 2.0;

    final cx = rawX
        .clamp(_edgePadding, math.max(_edgePadding, game.size.x - _edgePadding))
        .toDouble();
    final cy = rawY
        .clamp(
          _edgePadding,
          math.max(_edgePadding, game.size.y - _edgePadding - 18.0),
        )
        .toDouble();
    final center = Offset(cx, cy);
    final arcRect = Rect.fromCircle(center: center, radius: _radius);

    final power = game.power.clamp(0.0, 1.0);

    // 1. Track outline + background arc
    final outlinePaint = Paint()
      ..color = const Color(0xFF64748B).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth + 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _startAngle, _maxSweep, false, outlinePaint);

    final trackPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _startAngle, _maxSweep, false, trackPaint);

    // 2. Tick marks at 25%, 50%, 75% just outside the arc
    final tickPaint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.6)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final frac in const [0.25, 0.5, 0.75]) {
      final a = _startAngle + _maxSweep * frac;
      final ca = math.cos(a);
      final sa = math.sin(a);
      canvas.drawLine(
        Offset(cx + ca * (_radius + 5.5), cy + sa * (_radius + 5.5)),
        Offset(cx + ca * (_radius + 10.5), cy + sa * (_radius + 10.5)),
        tickPaint,
      );
    }

    // 3. Power fill arc + soft glow + knob
    final fillColor = _colorForPower(power);
    final sweep = _maxSweep * power;
    if (power > 0.005) {
      final glowPaint = Paint()
        ..color = fillColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth + 4.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawArc(arcRect, _startAngle, sweep, false, glowPaint);

      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, _startAngle, sweep, false, fillPaint);
    }

    // Knob at current fill endpoint
    final knobAngle = _startAngle + sweep;
    final knobCenter = Offset(
      cx + math.cos(knobAngle) * _radius,
      cy + math.sin(knobAngle) * _radius,
    );
    canvas.drawCircle(
      knobCenter,
      5.0,
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // 4. Label below the lowest point of the arc
    final labelText = state == GameState.charging
        ? '${(power * 100).round()}%'
        : 'HOLD';
    final labelColor = state == GameState.charging
        ? fillColor
        : const Color(0xFF94A3B8);

    final tp = TextPainter(
      text: TextSpan(
        text: labelText,
        style: TextStyle(
          color: labelColor,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2.0, cy + _radius + 10.0));
  }

  static Color _colorForPower(double p) {
    if (p <= 0.55) {
      return Color.lerp(GC.dartColor, GC.goldColor, p / 0.55) ?? GC.dartColor;
    }
    return Color.lerp(GC.goldColor, GC.bullColor, (p - 0.55) / 0.45) ??
        GC.bullColor;
  }
}
