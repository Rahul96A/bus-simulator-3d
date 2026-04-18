import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Normalised control inputs that the bus physics reads each frame.
///
/// Multiple input sources (touch buttons, keyboard, gamepad) all write to
/// this single provider, and [BusController] only reads from here. That
/// keeps platform-specific input code out of the physics logic.
@immutable
class InputState {
  /// 0..1
  final double throttle;
  final double brake;

  /// -1..1
  final double steer;

  final bool hornPressed;
  final bool handbrake;

  const InputState({
    this.throttle = 0,
    this.brake = 0,
    this.steer = 0,
    this.hornPressed = false,
    this.handbrake = false,
  });

  InputState copyWith({
    double? throttle,
    double? brake,
    double? steer,
    bool? hornPressed,
    bool? handbrake,
  }) =>
      InputState(
        throttle: throttle ?? this.throttle,
        brake: brake ?? this.brake,
        steer: steer ?? this.steer,
        hornPressed: hornPressed ?? this.hornPressed,
        handbrake: handbrake ?? this.handbrake,
      );
}

class InputController extends StateNotifier<InputState> {
  InputController() : super(const InputState());

  void setThrottle(double v) =>
      state = state.copyWith(throttle: v.clamp(0.0, 1.0));
  void setBrake(double v) => state = state.copyWith(brake: v.clamp(0.0, 1.0));
  void setSteer(double v) => state = state.copyWith(steer: v.clamp(-1.0, 1.0));
  void setHorn(bool v) => state = state.copyWith(hornPressed: v);
  void setHandbrake(bool v) => state = state.copyWith(handbrake: v);

  /// Releases everything — used when the game pauses.
  void releaseAll() => state = const InputState();
}

final inputStateProvider =
    StateNotifierProvider<InputController, InputState>((ref) {
  return InputController();
});
