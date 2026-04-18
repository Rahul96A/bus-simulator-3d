import 'dart:math' as math;

import 'package:flame_forge2d/flame_forge2d.dart';

/// Small math helpers shared by components. Keeping these in one place
/// avoids copy-pasted ad-hoc conversions throughout the codebase.
class MathUtils {
  MathUtils._();

  /// Convert degrees to radians.
  static double deg2rad(double deg) => deg * math.pi / 180.0;

  /// Convert radians to degrees.
  static double rad2deg(double rad) => rad * 180.0 / math.pi;

  /// Smoothly interpolate `a` toward `b` so that at time `dt` you've closed
  /// `(1 - e^(-rate * dt))` of the remaining distance. Frame-rate independent.
  static double damp(double a, double b, double rate, double dt) {
    final t = 1 - math.exp(-rate * dt);
    return a + (b - a) * t;
  }

  static Vector2 dampVec(Vector2 a, Vector2 b, double rate, double dt) {
    final t = 1 - math.exp(-rate * dt);
    return a + (b - a) * t;
  }

  /// Clamp a scalar value.
  static double clamp(double v, double min, double max) =>
      v < min ? min : (v > max ? max : v);

  /// Signed shortest angle delta in radians, wrapped to [-pi, pi].
  static double angleDelta(double a, double b) {
    var d = (b - a) % (2 * math.pi);
    if (d > math.pi) d -= 2 * math.pi;
    if (d < -math.pi) d += 2 * math.pi;
    return d;
  }
}
