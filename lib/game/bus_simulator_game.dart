import 'dart:async';

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/audio_manager.dart';
import '../components/bus/bus.dart';
import '../components/effects/parallax_environment.dart';
import '../components/route/route_manager.dart';
import '../core/game_config.dart';
import '../input/gamepad_input.dart';
import '../input/keyboard_input.dart';
import '../state/game_providers.dart';
import '../state/game_state.dart';
import '../state/input_state.dart';

/// Root Flame game.
///
/// Built on [Forge2DGame] (Box2D) so we get rigid-body dynamics for free —
/// momentum, friction, and collisions against road barriers behave like a
/// real vehicle. We disable gravity because this is a top-down view.
///
/// Implementation notes:
///   * A fixed timestep of [GameConfig.fixedTimeStep] drives physics for
///     deterministic behaviour regardless of frame rate (see [update]).
///   * The HUD lives in Flutter widgets (overlays), NOT in Flame components,
///     so text scaling / accessibility settings apply automatically.
///   * Riverpod [WidgetRef] is injected from above so Flame components can
///     push telemetry back into the state store.
class BusSimulatorGame extends Forge2DGame with HasKeyboardHandlerComponents {
  BusSimulatorGame({required this.ref})
      : super(
          gravity: Vector2.zero(),
          // One Forge2D meter = one real meter; camera zoom = pixelsPerMeter.
          zoom: GameConfig.pixelsPerMeter,
        );

  final WidgetRef ref;

  late final AudioManager audio;
  late final RouteManager route;
  late final Bus bus;
  late final ParallaxEnvironment environment;
  late final KeyboardInputComponent keyboardInput;
  late final GamepadInputComponent gamepadInput;

  /// Physics accumulator for fixed-step integration.
  double _physicsAccumulator = 0;

  /// Cached status so we only react to transitions (not every frame).
  GameStatus _lastStatus = GameStatus.booting;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // --- Environment / parallax -----------------------------------------
    environment = ParallaxEnvironment();
    await camera.backdrop.add(environment);

    // --- Route (road, stops, obstacles) ---------------------------------
    route = RouteManager(ref: ref);
    await world.add(route);

    // --- Bus -------------------------------------------------------------
    bus = Bus(ref: ref, spawn: route.spawnPoint);
    await world.add(bus);

    // --- Camera ----------------------------------------------------------
    camera.follow(bus, maxSpeed: 600, snap: true);
    camera.viewfinder.zoom = GameConfig.pixelsPerMeter;
    camera.viewfinder.anchor = Anchor.center;

    // --- Audio -----------------------------------------------------------
    audio = AudioManager();
    await audio.preload();
    unawaited(audio.startAmbient());

    // --- Input (keyboard on desktop) ------------------------------------
    keyboardInput = KeyboardInputComponent(ref: ref);
    await add(keyboardInput);

    // --- Input (gamepad via HardwareKeyboard) ---------------------------
    gamepadInput = GamepadInputComponent(ref: ref);
    await add(gamepadInput);

    // --- FPS meter (debug only) -----------------------------------------
    if (GameConfig.showFps) {
      await camera.viewport.add(FpsTextComponent(
        position: Vector2(8, 8),
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Color(0xFFFFC107),
            fontSize: 10,
            fontFamily: 'DigitalDash',
          ),
        ),
      ));
    }

    // Kick off the run.
    ref.read(gameStateProvider.notifier).startRun(
          firstStop: route.firstStopName,
          passengers: route.totalPassengers,
        );
  }

  // ---------------------------------------------------------------------
  // FIXED TIMESTEP LOOP
  // ---------------------------------------------------------------------
  //
  // Forge2D internally uses a fixed step already, but gameplay systems
  // (bus control, fuel burn, audio pitch) benefit from the same cadence
  // so that behaviour is independent of frame rate. We clamp the
  // substeps to prevent the spiral-of-death on slow devices.
  @override
  void update(double dt) {
    final state = ref.read(gameStateProvider);
    _reactToStatusChange(state.status);

    if (state.status != GameStatus.playing) {
      // Still step Flame's own tree (animations) but skip physics.
      super.update(0);
      return;
    }

    _physicsAccumulator += dt;
    var steps = 0;
    while (_physicsAccumulator >= GameConfig.fixedTimeStep &&
        steps < GameConfig.maxSubSteps) {
      super.update(GameConfig.fixedTimeStep);
      _physicsAccumulator -= GameConfig.fixedTimeStep;
      steps++;
    }
    // If we had to drop steps (device lagging), throw away leftover
    // accumulator to avoid runaway catch-up.
    if (steps >= GameConfig.maxSubSteps) {
      _physicsAccumulator = 0;
      if (kDebugMode) {
        debugPrint('[BusSimulatorGame] physics dropped frames – device slow?');
      }
    }

    // --- Side-effects driven by telemetry -----------------------------
    environment.setScrollSpeed(state.speedKmh);
    unawaited(audio.updateEngineForSpeed(state.speedKmh));

    // Horn is a one-shot tied to input.
    final input = ref.read(inputStateProvider);
    if (input.hornPressed) {
      unawaited(audio.playHorn());
      ref.read(inputStateProvider.notifier).setHorn(false);
    }
  }

  void _reactToStatusChange(GameStatus newStatus) {
    if (newStatus == _lastStatus) return;
    _lastStatus = newStatus;
    switch (newStatus) {
      case GameStatus.gameOver:
      case GameStatus.finished:
        overlays.add('gameOver');
        unawaited(audio.pauseEngine());
        HapticFeedback.heavyImpact();
        break;
      case GameStatus.paused:
        overlays.add('pause');
        unawaited(audio.pauseEngine());
        break;
      case GameStatus.playing:
        overlays.remove('pause');
        overlays.remove('gameOver');
        unawaited(audio.resumeEngine());
        break;
      case GameStatus.booting:
        break;
    }
  }

  // --- Overlay helpers --------------------------------------------------

  void pauseGame() {
    ref.read(inputStateProvider.notifier).releaseAll();
    ref.read(gameStateProvider.notifier).pause();
    HapticFeedback.selectionClick();
  }

  void resumeGame() {
    ref.read(gameStateProvider.notifier).resume();
  }

  Future<void> restart() async {
    ref.read(gameStateProvider.notifier).reset();
    await route.reset();
    bus.resetTo(route.spawnPoint);
    ref.read(gameStateProvider.notifier).startRun(
          firstStop: route.firstStopName,
          passengers: route.totalPassengers,
        );
  }

  @override
  void onRemove() {
    audio.dispose();
    super.onRemove();
  }
}
