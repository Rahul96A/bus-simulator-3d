import 'dart:math' as math;

import 'package:flame_forge2d/flame_forge2d.dart';

import '../../core/game_config.dart';
import '../../state/game_state.dart';

/// Snapshot of what the bus did this step. Returned from [BusController.step]
/// so the owning [Bus] can push telemetry to the HUD without reading the
/// body again.
class BusControllerState {
  final double speedMs;      // signed forward speed in m/s
  final double speedKmh;     // km/h (abs, signed reversed if reverse gear)
  final double steerAngle;   // current steer deflection in radians

  const BusControllerState({
    required this.speedMs,
    required this.speedKmh,
    required this.steerAngle,
  });
}

/// Pure vehicle dynamics. Given input state each step, it applies forces
/// and torques to the underlying [Body] and returns a telemetry snapshot.
///
/// Tuning lives in [GameConfig] so we don't bake numbers into code. The
/// physics model is a simplified "arcade" one:
///
///   * Engine force pushes along the chassis forward axis.
///   * Lateral velocity is bled off every frame (tire grip) so the bus
///     doesn't slide sideways forever.
///   * Steering applies torque proportional to forward speed so the bus
///     turns in place poorly but carves at speed — feels like a long vehicle.
class BusController {
  BusController({required this.body});

  final Body body;

  /// Current steer deflection in radians (smoothed toward input).
  double _steerRad = 0;

  /// Pure angle the tires are currently pointed (for visual wheel turn).
  double get currentSteerAngle => _steerRad;

  BusControllerState step(
    double dt, {
    required double throttle,
    required double brake,
    required double steer,
    required bool handbrake,
    required Gear gear,
    required double fuel,
  }) {
    // 1. Smooth the steering to avoid snapping (real buses turn slowly).
    final targetSteerRad =
        steer * _deg2rad(GameConfig.maxSteerDegrees);
    final maxStep = _deg2rad(GameConfig.steerRateDegPerSec) * dt;
    if ((targetSteerRad - _steerRad).abs() < maxStep) {
      _steerRad = targetSteerRad;
    } else {
      _steerRad += maxStep * (targetSteerRad > _steerRad ? 1 : -1);
    }

    // 2. Compute chassis-local velocity.
    final forwardDir = Vector2(math.cos(body.angle), math.sin(body.angle));
    final rightDir = Vector2(-math.sin(body.angle), math.cos(body.angle));
    final v = body.linearVelocity;
    final forwardSpeed = v.dot(forwardDir);      // signed m/s
    final lateralSpeed = v.dot(rightDir);

    // 3. Kill most lateral velocity each frame → tire grip.
    //    Use mass * vel to derive impulse, damped by a grip factor.
    const gripFactor = 0.92;
    final lateralImpulse =
        rightDir.scaled(-lateralSpeed * body.mass * gripFactor);
    body.applyLinearImpulse(lateralImpulse);

    // 4. Engine / brake force along forward axis.
    final effectiveThrottle = fuel > 0 ? throttle : 0.0;
    final maxFwdMs = GameConfig.maxSpeedKmh / 3.6;
    final maxRevMs = GameConfig.reverseSpeedKmh / 3.6;

    double targetAccel;
    switch (gear) {
      case Gear.drive:
        if (effectiveThrottle > 0 && forwardSpeed < maxFwdMs) {
          targetAccel = GameConfig.acceleration * effectiveThrottle;
        } else if (effectiveThrottle == 0 && forwardSpeed > 0) {
          // Engine braking when coasting.
          targetAccel = -GameConfig.engineBraking;
        } else {
          targetAccel = 0;
        }
        break;
      case Gear.reverse:
        if (effectiveThrottle > 0 && forwardSpeed > -maxRevMs) {
          targetAccel = -GameConfig.acceleration * 0.6 * effectiveThrottle;
        } else {
          targetAccel = 0;
        }
        break;
      case Gear.neutral:
        targetAccel = 0;
        break;
    }

    // Brake pedal decelerates regardless of gear.
    if (brake > 0) {
      final dir = forwardSpeed >= 0 ? -1 : 1;
      targetAccel += dir * GameConfig.brakeForce * brake;
    }

    // Handbrake locks rear wheels — add strong forward friction.
    if (handbrake) {
      final dir = forwardSpeed >= 0 ? -1 : 1;
      targetAccel += dir * GameConfig.brakeForce * 1.2;
    }

    // Baseline rolling friction (always opposes motion).
    if (forwardSpeed.abs() > 0.05) {
      targetAccel -= GameConfig.rollingFriction * forwardSpeed.sign;
    }

    final force = forwardDir.scaled(targetAccel * body.mass);
    body.applyForce(force);

    // 5. Steering torque. Bicycle-model approximation — torque scales with
    //    speed so the bus turns on the move but barely pivots at a standstill.
    final speedFactor = (forwardSpeed.abs() / maxFwdMs).clamp(0.05, 1.0);
    final desiredAngularVel =
        forwardSpeed / GameConfig.busLengthMeters * math.tan(_steerRad);
    final angularError = desiredAngularVel - body.angularVelocity;
    final torque = angularError * body.mass * 4.0 * speedFactor;
    body.applyTorque(torque);

    // 6. Build telemetry.
    final signedKmh = (forwardSpeed * 3.6);
    return BusControllerState(
      speedMs: forwardSpeed,
      speedKmh: signedKmh,
      steerAngle: _steerRad,
    );
  }

  static double _deg2rad(double d) => d * math.pi / 180.0;
}
