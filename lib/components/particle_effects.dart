import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/particles.dart';
import 'package:flutter/painting.dart'
    show FontWeight, Shadow, TextPainter, TextSpan, TextStyle;

import '../config/game_constants.dart';
import '../game/dart_game.dart';

/// World ground plane at y = 0, dynamically tinted by the active sky phase.
class GroundComponent extends Component with HasGameReference<DartGame> {
  @override
  void render(Canvas canvas) {
    final fillPaint = Paint()..color = game.bg.current.ground;
    canvas.drawRect(const Rect.fromLTRB(-2000, 0, 4000, 1200), fillPaint);

    final lineGlow = Paint()
      ..color = GC.groundLineColor.withValues(alpha: 0.25)
      ..strokeWidth = 6.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawLine(const Offset(-2000, 0), const Offset(4000, 0), lineGlow);

    final linePaint = Paint()
      ..color = GC.groundLineColor.withValues(alpha: 0.65)
      ..strokeWidth = 2.0;
    canvas.drawLine(const Offset(-2000, 0), const Offset(4000, 0), linePaint);
  }
}

/// Minimalist neon launcher stand at the fixed launch coordinates.
class LauncherStandComponent extends Component {
  @override
  void render(Canvas canvas) {
    final postPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      const Offset(GC.launchX - 18, 0),
      const Offset(GC.launchX - 18, -GC.launchHeight + 10),
      postPaint,
    );

    final ringGlow = Paint()
      ..color = GC.dartColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(
      const Offset(GC.launchX, -GC.launchHeight),
      10,
      ringGlow,
    );

    final ringPaint = Paint()
      ..color = GC.dartColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(
      const Offset(GC.launchX, -GC.launchHeight),
      10,
      ringPaint,
    );
  }
}

/// Spawns a radial particle burst on target impact.
void spawnHitBurst(
  World world,
  Vector2 pos, {
  required bool isBull,
  Color primaryColor = GC.dartColor,
}) {
  final rng = math.Random();
  final count = isBull ? 40 : 18;
  world.add(
    ParticleSystemComponent(
      position: pos.clone(),
      particle: Particle.generate(
        count: count,
        lifespan: isBull ? 0.65 : 0.45,
        generator: (i) {
          final angle = rng.nextDouble() * math.pi * 2.0;
          final speed = (isBull ? 120.0 : 80.0) + rng.nextDouble() * 220.0;
          final vx = math.cos(angle) * speed;
          final vy = math.sin(angle) * speed - 60.0;
          final color = isBull
              ? (i.isEven ? GC.bullColor : GC.goldColor)
              : primaryColor;
          final radius = (isBull ? 2.5 : 2.0) + rng.nextDouble() * 2.8;
          return AcceleratedParticle(
            speed: Vector2(vx, vy),
            acceleration: Vector2(0, 480),
            child: CircleParticle(
              radius: radius,
              paint: Paint()..color = color,
            ),
          );
        },
      ),
    ),
  );
}

/// Spawns a small fiery trail puff behind the dart in Fire Mode.
void spawnFireTrail(World world, Vector2 pos) {
  final rng = math.Random();
  world.add(
    ParticleSystemComponent(
      position: pos.clone(),
      particle: Particle.generate(
        count: 2,
        lifespan: 0.35,
        generator: (i) {
          final jitterX = (rng.nextDouble() - 0.5) * 40.0;
          final jitterY = (rng.nextDouble() - 0.5) * 40.0;
          final color = i == 0 ? GC.goldColor : const Color(0xFFF97316);
          return AcceleratedParticle(
            speed: Vector2(jitterX - 25.0, jitterY - 15.0),
            acceleration: Vector2(0, -40.0),
            child: CircleParticle(
              radius: 2.2 + rng.nextDouble() * 2.2,
              paint: Paint()..color = color.withValues(alpha: 0.85),
            ),
          );
        },
      ),
    ),
  );
}

/// Spawns metallic spark particles when the dart bounces off a neon barrier.
void spawnSparks(World world, Vector2 pos) {
  final rng = math.Random();
  world.add(
    ParticleSystemComponent(
      position: pos.clone(),
      particle: Particle.generate(
        count: 24,
        lifespan: 0.4,
        generator: (i) {
          // 100..260 degrees in screen space (mostly backward/left and up)
          final deg = 100.0 + rng.nextDouble() * 160.0;
          final rad = deg * math.pi / 180.0;
          final speed = 200.0 + rng.nextDouble() * 220.0;
          final vx = math.cos(rad) * speed;
          final vy = math.sin(rad) * speed;
          final color = switch (i % 3) {
            0 => const Color(0xFFFFFFFF),
            1 => GC.goldColor,
            _ => GC.barrierColor,
          };
          return AcceleratedParticle(
            speed: Vector2(vx, vy),
            acceleration: Vector2(0, 600),
            child: CircleParticle(
              radius: 1.8 + rng.nextDouble() * 1.6,
              paint: Paint()..color = color,
            ),
          );
        },
      ),
    ),
  );
}

/// Spawns rotating neon/gold shards when a Fire Mode dart shatters a barrier.
void spawnBarrierShatter(World world, Vector2 pos) {
  final rng = math.Random();
  world.add(
    ParticleSystemComponent(
      position: pos.clone(),
      particle: Particle.generate(
        count: 28,
        lifespan: 0.6,
        generator: (i) {
          final angle = rng.nextDouble() * math.pi * 2.0;
          final speed = 150.0 + rng.nextDouble() * 230.0;
          final vx = math.cos(angle) * speed;
          final vy = math.sin(angle) * speed - 90.0;
          final rot = (rng.nextBool() ? 1.0 : -1.0) * (2.0 + rng.nextDouble() * 6.0);
          final color = i.isEven ? GC.barrierColor : GC.goldColor;
          return AcceleratedParticle(
            speed: Vector2(vx, vy),
            acceleration: Vector2(0, 700),
            child: RotatingParticle(
              to: rot,
              child: ComputedParticle(
                renderer: (canvas, particle) {
                  final alpha = (1.0 - particle.progress).clamp(0.0, 1.0);
                  canvas.drawRect(
                    const Rect.fromLTWH(-3.5, -1.5, 7.0, 3.0),
                    Paint()..color = color.withValues(alpha: alpha),
                  );
                },
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Self-managed rising and fading floating score callout.
class FloatingText extends PositionComponent {
  FloatingText({
    required this.text,
    required Vector2 position,
    required this.color,
    this.fontSize = 22.0,
  }) : super(position: position.clone(), anchor: Anchor.center);

  final String text;
  final Color color;
  final double fontSize;

  static const double _lifespan = 0.9;
  static const double _riseDistance = 60.0;
  double _elapsed = 0.0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y -= (_riseDistance / _lifespan) * dt;
    if (_elapsed >= _lifespan) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final progress = (_elapsed / _lifespan).clamp(0.0, 1.0);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color.withValues(alpha: alpha),
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.0,
          shadows: [
            Shadow(
              color: const Color(0xFF000000).withValues(alpha: alpha * 0.7),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2.0, -tp.height / 2.0));
  }
}
