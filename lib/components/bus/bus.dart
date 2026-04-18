import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game_config.dart';
import '../../state/game_providers.dart';
import '../../state/game_state.dart';
import '../../state/input_state.dart';
import '../effects/particle_effects.dart';
import 'bus_controller.dart';
import 'bus_sprite.dart';

/// The player's bus. A [BodyComponent] gives us physics (momentum,
/// collisions) while the visual lives in a child [BusSprite].
///
/// Coordinates are in Forge2D meters; use [GameConfig.pixelsPerMeter] to
/// convert if you need pixels.
class Bus extends BodyComponent {
  Bus({required this.ref, required Vector2 spawn})
      : _spawn = spawn.clone(),
        super(renderBody: GameConfig.showPhysicsDebug);

  final WidgetRef ref;
  Vector2 _spawn;

  late final BusController controller;
  late final BusSprite _sprite;
  late final BusParticleEmitter _particles;

  /// Total distance travelled this run (meters).
  double _distance = 0;

  /// Cached for efficient telemetry: last frame's position (meters).
  final Vector2 _lastPos = Vector2.zero();

  @override
  Body createBody() {
    final shape = PolygonShape()
      ..setAsBox(
        GameConfig.busLengthMeters / 2,
        GameConfig.busWidthMeters / 2,
        Vector2.zero(),
        0,
      );
    final fixtureDef = FixtureDef(shape)
      ..density =
          GameConfig.busMassKg /
              (GameConfig.busLengthMeters * GameConfig.busWidthMeters)
      ..friction = 0.4
      ..restitution = 0.05
      ..userData = this;

    final bodyDef = BodyDef()
      ..type = BodyType.dynamic
      ..position = _spawn
      ..angle = 0
      ..linearDamping = 0.6   // air + rolling friction baseline
      ..angularDamping = 4.0; // keeps the chassis from spinning freely

    final body = world.createBody(bodyDef)..createFixture(fixtureDef);
    return body;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    controller = BusController(body: body);
    _sprite = BusSprite(
      size: Vector2(GameConfig.busLengthMeters, GameConfig.busWidthMeters),
    );
    await add(_sprite);

    _particles = BusParticleEmitter(
      busSize: Vector2(GameConfig.busLengthMeters, GameConfig.busWidthMeters),
    );
    await add(_particles);

    _lastPos.setFrom(body.position);
  }

  @override
  void update(double dt) {
    super.update(dt);

    final input = ref.read(inputStateProvider);
    final gameState = ref.read(gameStateProvider);
    final controllerState = controller.step(
      dt,
      throttle: input.throttle,
      brake: input.brake,
      steer: input.steer,
      handbrake: input.handbrake,
      gear: gameState.gear,
      fuel: gameState.fuel,
    );

    // --- Distance + fuel tracking -------------------------------------
    final delta = body.position.distanceTo(_lastPos);
    _distance += delta;
    _lastPos.setFrom(body.position);

    final burnRate = _fuelBurnRate(input.throttle, controllerState.speedMs);
    final newFuel = (gameState.fuel - burnRate * dt).clamp(0.0, double.infinity);

    // --- Push telemetry to Riverpod -----------------------------------
    ref.read(gameStateProvider.notifier).updateTelemetry(
          speedKmh: controllerState.speedKmh,
          throttle: input.throttle,
          brake: input.brake,
          steer: input.steer,
          fuel: newFuel,
          distanceMeters: _distance,
          gear: gameState.gear,
        );

    // Sprite visuals (wheel spin, brake lights).
    _sprite.syncFromState(
      speedKmh: controllerState.speedKmh,
      braking: input.brake > 0.1,
      reversing: gameState.gear == Gear.reverse,
      steer: input.steer,
    );

    // Particle emitter telemetry (exhaust/brake dust/speed lines).
    _particles.updateTelemetry(
      throttle: input.throttle,
      brake: input.brake,
      speedKmh: controllerState.speedKmh,
    );

    // Out of fuel ends the run.
    if (newFuel <= 0 && gameState.status == GameStatus.playing) {
      ref.read(gameStateProvider.notifier).endRun(crashed: false);
    }
  }

  double _fuelBurnRate(double throttle, double speedMs) {
    final idle = GameConfig.litresPerSecIdle;
    final full = GameConfig.litresPerSecAtFullThrottle;
    // Simple linear model + a tiny term for high-speed drag.
    final dragTerm = math.max(0, (speedMs - 15) * 0.001);
    return idle + (full - idle) * throttle + dragTerm;
  }

  /// Reset bus to a fresh spawn (called on restart).
  void resetTo(Vector2 spawn) {
    _spawn = spawn.clone();
    body.setTransform(spawn, 0);
    body.linearVelocity.setZero();
    body.angularVelocity = 0;
    _distance = 0;
    _lastPos.setFrom(spawn);
  }

  /// Called by the physics world contact listener when the bus touches
  /// an obstacle. Severity 0..1.
  void onImpact(double severity) {
    if (severity < 0.2) return;
    HapticFeedback.heavyImpact();
    if (severity > 0.75) {
      ref.read(gameStateProvider.notifier).endRun(crashed: true);
    }
  }

  /// World-space forward direction (unit vector).
  Vector2 get forward => Vector2(math.cos(body.angle), math.sin(body.angle));
}
