import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/game_config.dart';
import 'game_state.dart';

/// Controller that mutates [GameState]. Exposed via [gameStateProvider].
///
/// All calls from Flame components go through this controller so we never
/// reach into game widgets directly — the provider is the only source of
/// truth shared between the Flame world and the Flutter HUD.
class GameStateController extends StateNotifier<GameState> {
  GameStateController()
      : super(const GameState(
          fuel: GameConfig.fuelCapacityLitres,
          fuelCapacity: GameConfig.fuelCapacityLitres,
        ));

  // --- Lifecycle ---------------------------------------------------------

  void startRun({required String firstStop, required int passengers}) {
    state = GameState(
      status: GameStatus.playing,
      gear: Gear.drive,
      fuel: GameConfig.fuelCapacityLitres,
      fuelCapacity: GameConfig.fuelCapacityLitres,
      passengersRemaining: passengers,
      currentStopName: 'Depot',
      nextStopName: firstStop,
    );
  }

  void pause() {
    if (state.status == GameStatus.playing) {
      state = state.copyWith(status: GameStatus.paused);
    }
  }

  void resume() {
    if (state.status == GameStatus.paused) {
      state = state.copyWith(status: GameStatus.playing);
    }
  }

  void endRun({required bool crashed}) {
    state = state.copyWith(
      status: crashed ? GameStatus.gameOver : GameStatus.finished,
    );
  }

  void reset() {
    state = const GameState(
      fuel: GameConfig.fuelCapacityLitres,
      fuelCapacity: GameConfig.fuelCapacityLitres,
    );
  }

  // --- Frame updates from the Flame world --------------------------------

  /// Called from [Bus.update] once per physics step with the latest telemetry.
  /// We avoid creating a new [GameState] if nothing meaningfully changed —
  /// this keeps Riverpod listeners quiet when the bus is idle.
  void updateTelemetry({
    required double speedKmh,
    required double throttle,
    required double brake,
    required double steer,
    required double fuel,
    required double distanceMeters,
    required Gear gear,
  }) {
    // Rebuilds on sub-km/h jitter are wasteful — round for dashboard reads.
    final roundedSpeed = double.parse(speedKmh.toStringAsFixed(1));
    if (roundedSpeed == state.speedKmh &&
        gear == state.gear &&
        (throttle - state.throttle).abs() < 0.01 &&
        (brake - state.brake).abs() < 0.01 &&
        (steer - state.steer).abs() < 0.01 &&
        (fuel - state.fuel).abs() < 0.05 &&
        (distanceMeters - state.distanceMeters).abs() < 0.5) {
      return;
    }
    state = state.copyWith(
      speedKmh: roundedSpeed,
      throttle: throttle,
      brake: brake,
      steer: steer,
      fuel: fuel,
      distanceMeters: distanceMeters,
      gear: gear,
    );
  }

  void setGear(Gear gear) => state = state.copyWith(gear: gear);

  void awardScore(int delta) =>
      state = state.copyWith(score: state.score + delta);

  void boardPassengers(int boarding) {
    state = state.copyWith(
      passengersOnboard: state.passengersOnboard + boarding,
      passengersRemaining:
          (state.passengersRemaining - boarding).clamp(0, 9999),
    );
  }

  void arriveAtStop(String name, {String nextStop = '—'}) {
    state = state.copyWith(
      currentStopName: name,
      nextStopName: nextStop,
    );
  }
}

final gameStateProvider =
    StateNotifierProvider<GameStateController, GameState>((ref) {
  return GameStateController();
});

/// Convenience selectors — widgets can subscribe to only the slice they need.
final speedKmhProvider =
    Provider<double>((ref) => ref.watch(gameStateProvider).speedKmh);
final gameStatusProvider =
    Provider<GameStatus>((ref) => ref.watch(gameStateProvider).status);
final fuelRatioProvider =
    Provider<double>((ref) => ref.watch(gameStateProvider).fuelRatio);
