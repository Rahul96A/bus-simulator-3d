import 'package:flutter/foundation.dart';

/// Centralised, tweakable tuning constants.
///
/// Keep *all* magic numbers here so designers can balance the game without
/// hunting through component code. Values use real-world-ish units
/// (meters, km/h) and are converted to Flame world units inside the bus
/// controller.
@immutable
class GameConfig {
  // --- World / rendering ---
  /// Logical pixels per meter. 32 px = 1m keeps sprite atlases modest.
  static const double pixelsPerMeter = 32.0;

  /// Target frame rate. We use a fixed-step physics loop; rendering is free.
  static const int targetFps = 60;

  /// Fixed physics step (1/60s). Everything in Bus/Route integrates using this.
  static const double fixedTimeStep = 1 / 60;

  /// Maximum substeps allowed per frame if the device stalls (prevents
  /// "spiral of death" on slow devices).
  static const int maxSubSteps = 5;

  // --- Camera ---
  static const double cameraLerp = 6.0;        // higher = snappier follow
  static const double cameraLookAhead = 3.0;   // meters ahead of the bus
  static const double parallaxBaseSpeed = 40;  // px/sec @ zoom 1

  // --- Bus dynamics (rough but feels right) ---
  static const double busLengthMeters = 12.0;
  static const double busWidthMeters = 2.55;
  static const double busMassKg = 12500.0;
  static const double maxSpeedKmh = 90.0;
  static const double reverseSpeedKmh = 18.0;
  static const double acceleration = 3.2;      // m/s^2 at full throttle
  static const double brakeForce = 7.0;        // m/s^2
  static const double engineBraking = 0.8;     // m/s^2 when off throttle
  static const double rollingFriction = 0.35;  // m/s^2 baseline friction
  static const double maxSteerDegrees = 35.0;
  static const double steerRateDegPerSec = 90.0;

  // --- Fuel / gameplay ---
  static const double fuelCapacityLitres = 240.0;
  static const double litresPerSecAtFullThrottle = 0.09;
  static const double litresPerSecIdle = 0.015;

  // --- Audio ---
  static const double enginePitchMin = 0.6;
  static const double enginePitchMax = 1.8;
  static const double engineVolume = 0.7;

  // --- Dev flags ---
  static const bool showPhysicsDebug = false;
  static const bool showFps = kDebugMode;
}
