import 'package:flutter/foundation.dart';

/// High-level phases the game can be in. The [BusSimulatorGame] reads this to
/// decide whether to step physics, which overlays to show, etc.
enum GameStatus { booting, playing, paused, gameOver, finished }

enum Gear { reverse, neutral, drive }

/// Immutable snapshot of gameplay state that Riverpod broadcasts to any widget
/// or component that needs it. We keep it small & value-based so rebuilds stay
/// cheap (the dashboard reads it 60x/sec).
@immutable
class GameState {
  final GameStatus status;
  final Gear gear;

  /// Current speed in km/h (signed: negative = reversing).
  final double speedKmh;

  /// 0.0 - 1.0
  final double throttle;
  final double brake;

  /// -1.0 (full left) .. 1.0 (full right)
  final double steer;

  /// Remaining fuel in litres.
  final double fuel;
  final double fuelCapacity;

  /// Distance travelled this run, meters.
  final double distanceMeters;

  /// Passengers onboard vs. waiting to board at the next stop.
  final int passengersOnboard;
  final int passengersRemaining;

  /// Score awarded for smooth driving, on-time stops, etc.
  final int score;

  /// Current route / stop names for the HUD.
  final String currentStopName;
  final String nextStopName;

  const GameState({
    this.status = GameStatus.booting,
    this.gear = Gear.neutral,
    this.speedKmh = 0,
    this.throttle = 0,
    this.brake = 0,
    this.steer = 0,
    this.fuel = 240,
    this.fuelCapacity = 240,
    this.distanceMeters = 0,
    this.passengersOnboard = 0,
    this.passengersRemaining = 0,
    this.score = 0,
    this.currentStopName = 'Depot',
    this.nextStopName = '—',
  });

  double get fuelRatio => (fuel / fuelCapacity).clamp(0.0, 1.0);

  GameState copyWith({
    GameStatus? status,
    Gear? gear,
    double? speedKmh,
    double? throttle,
    double? brake,
    double? steer,
    double? fuel,
    double? fuelCapacity,
    double? distanceMeters,
    int? passengersOnboard,
    int? passengersRemaining,
    int? score,
    String? currentStopName,
    String? nextStopName,
  }) {
    return GameState(
      status: status ?? this.status,
      gear: gear ?? this.gear,
      speedKmh: speedKmh ?? this.speedKmh,
      throttle: throttle ?? this.throttle,
      brake: brake ?? this.brake,
      steer: steer ?? this.steer,
      fuel: fuel ?? this.fuel,
      fuelCapacity: fuelCapacity ?? this.fuelCapacity,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      passengersOnboard: passengersOnboard ?? this.passengersOnboard,
      passengersRemaining: passengersRemaining ?? this.passengersRemaining,
      score: score ?? this.score,
      currentStopName: currentStopName ?? this.currentStopName,
      nextStopName: nextStopName ?? this.nextStopName,
    );
  }
}
