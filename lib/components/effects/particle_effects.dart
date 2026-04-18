import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';

import '../../core/game_config.dart';

/// Emits puffs of exhaust, brake dust, and speed lines trailing the bus.
///
/// Lives as a child of the [Bus] so positions are already in the bus's
/// local space — `Vector2.zero()` is the centre of the chassis. We emit via
/// Flame's built-in [ParticleSystemComponent] so the engine handles lifetime
/// and GC for us.
class BusParticleEmitter extends Component {
  BusParticleEmitter({required this.busSize});

  /// Bus dimensions in meters so we can offset emitters to the rear.
  final Vector2 busSize;

  final math.Random _rng = math.Random();

  // Rate limiting — these counters decrement each frame so we don't spawn
  // a particle on every tick (would tank perf at 60 FPS).
  double _exhaustCooldown = 0;
  double _brakeCooldown = 0;
  double _speedLineCooldown = 0;

  double _throttle = 0;
  double _brake = 0;
  double _speedKmh = 0;

  /// Owning [Bus] calls this each frame with current telemetry.
  void updateTelemetry({
    required double throttle,
    required double brake,
    required double speedKmh,
  }) {
    _throttle = throttle;
    _brake = brake;
    _speedKmh = speedKmh;
  }

  @override
  void update(double dt) {
    super.update(dt);

    _exhaustCooldown -= dt;
    _brakeCooldown -= dt;
    _speedLineCooldown -= dt;

    // --- Exhaust (heavier the more throttle) ---------------------------
    if (_throttle > 0.05 && _exhaustCooldown <= 0) {
      _exhaustCooldown = 0.06 - _throttle * 0.04; // 20–60ms
      _emitExhaust();
    }

    // --- Brake dust (only when braking while moving forward) -----------
    if (_brake > 0.2 && _speedKmh.abs() > 10 && _brakeCooldown <= 0) {
      _brakeCooldown = 0.03;
      _emitBrakeDust();
    }

    // --- Speed lines (high speed "air" effect) -------------------------
    if (_speedKmh.abs() > GameConfig.maxSpeedKmh * 0.55 &&
        _speedLineCooldown <= 0) {
      _speedLineCooldown = 0.04;
      _emitSpeedLine();
    }
  }

  void _emitExhaust() {
    final rear = Vector2(-busSize.x / 2 - 0.2, busSize.y / 2 - 0.1);
    parent?.add(
      ParticleSystemComponent(
        position: rear,
        particle: Particle.generate(
          count: 1,
          lifespan: 0.8 + _rng.nextDouble() * 0.4,
          generator: (_) => AcceleratedParticle(
            acceleration: Vector2(-0.2, -0.6),
            speed: Vector2(-0.4 - _rng.nextDouble() * 0.6, -0.3),
            child: CircleParticle(
              radius: 0.18 + _rng.nextDouble() * 0.12,
              paint: Paint()
                ..color = Colors.white.withOpacity(0.25 + _throttle * 0.2)
                ..maskFilter =
                    const MaskFilter.blur(BlurStyle.normal, 0.25),
            ),
          ),
        ),
      ),
    );
  }

  void _emitBrakeDust() {
    for (final yOffset in [-busSize.y / 2 + 0.1, busSize.y / 2 - 0.1]) {
      final origin = Vector2(-busSize.x * 0.3, yOffset);
      parent?.add(
        ParticleSystemComponent(
          position: origin,
          particle: Particle.generate(
            count: 1,
            lifespan: 0.5,
            generator: (_) => AcceleratedParticle(
              acceleration: Vector2(0, -0.3),
              speed: Vector2(
                (_rng.nextDouble() - 0.5) * 0.6,
                -0.2 - _rng.nextDouble() * 0.3,
              ),
              child: CircleParticle(
                radius: 0.15 + _rng.nextDouble() * 0.1,
                paint: Paint()
                  ..color = const Color(0xFFB9A68D).withOpacity(0.45),
              ),
            ),
          ),
        ),
      );
    }
  }

  void _emitSpeedLine() {
    final side = _rng.nextBool() ? 1 : -1;
    final origin = Vector2(
      busSize.x * 0.2,
      side * (busSize.y / 2 + 0.4 + _rng.nextDouble() * 1.5),
    );
    parent?.add(
      ParticleSystemComponent(
        position: origin,
        particle: Particle.generate(
          count: 1,
          lifespan: 0.18,
          generator: (_) => MovingParticle(
            from: Vector2.zero(),
            to: Vector2(-2.0, 0),
            child: CircleParticle(
              radius: 0.06,
              paint: Paint()..color = Colors.white.withOpacity(0.5),
            ),
          ),
        ),
      ),
    );
  }
}
