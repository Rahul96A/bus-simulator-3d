import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Renders the bus chassis + wheels + brake lights above the physics body.
///
/// Falls back to a simple coloured rectangle if the sprite asset is missing,
/// which keeps the game bootable during early development when artists
/// haven't delivered final frames yet.
class BusSprite extends PositionComponent {
  BusSprite({required Vector2 size}) : super(size: size, anchor: Anchor.center);

  Sprite? _chassis;
  Sprite? _shadow;
  bool _braking = false;
  bool _reversing = false;
  double _wheelSpin = 0; // radians; rotates the wheel decals
  double _steer = 0;

  @override
  Future<void> onLoad() async {
    try {
      _chassis = await Sprite.load('bus/bus_side.png');
      _shadow = await Sprite.load('bus/bus_shadow.png');
    } catch (_) {
      // Assets missing → vector fallback below.
    }
  }

  void syncFromState({
    required double speedKmh,
    required bool braking,
    required bool reversing,
    required double steer,
  }) {
    _braking = braking;
    _reversing = reversing;
    _steer = steer;
    _wheelSpin += (speedKmh / 3.6) * 0.05; // visual only
  }

  @override
  void render(Canvas canvas) {
    // Shadow underneath (2.5D cue).
    if (_shadow != null) {
      _shadow!.render(canvas,
          size: size * 1.05,
          position: Vector2(size.x * -0.5 + 0.1, size.y * -0.5 + 0.1),
          overridePaint: Paint()..color = Colors.black.withOpacity(0.35));
    }

    if (_chassis != null) {
      _chassis!.render(canvas,
          size: size,
          position: Vector2(-size.x / 2, -size.y / 2));
    } else {
      _drawFallback(canvas);
    }

    _drawBrakeLights(canvas);
  }

  void _drawFallback(Canvas canvas) {
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: size.x,
      height: size.y,
    );
    final bodyPaint = Paint()..color = const Color(0xFFFFC107);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(0.3)),
      bodyPaint,
    );

    // Windows stripe.
    final window = Rect.fromCenter(
      center: const Offset(-size_x_hack, 0),
      width: size.x * 0.78,
      height: size.y * 0.45,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(window, const Radius.circular(0.1)),
      Paint()..color = const Color(0xFF0E1A2B),
    );

    // Headlights (front = +x).
    canvas.drawCircle(
      Offset(size.x / 2 - 0.2, -size.y / 2 + 0.3),
      0.15,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(size.x / 2 - 0.2, size.y / 2 - 0.3),
      0.15,
      Paint()..color = Colors.white,
    );

    // Wheels (rotated by spin for visual motion).
    _drawWheel(canvas, Offset(size.x * 0.30, size.y * 0.5));
    _drawWheel(canvas, Offset(size.x * 0.30, -size.y * 0.5));
    _drawWheel(canvas, Offset(-size.x * 0.32, size.y * 0.5));
    _drawWheel(canvas, Offset(-size.x * 0.32, -size.y * 0.5));
  }

  static const double size_x_hack = 0; // keep fallback centered

  void _drawWheel(Canvas canvas, Offset pos) {
    final paint = Paint()..color = const Color(0xFF1B1B1B);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    // Front two wheels steer.
    if (pos.dx > 0) {
      canvas.rotate(_steer * 0.6);
    }
    canvas.rotate(_wheelSpin);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 0.8, height: 0.35),
        const Radius.circular(0.1),
      ),
      paint,
    );
    canvas.restore();
  }

  void _drawBrakeLights(Canvas canvas) {
    if (!_braking && !_reversing) return;
    final color = _reversing ? Colors.white : const Color(0xFFFF3B30);
    final paint = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    // Rear = -x.
    canvas.drawCircle(Offset(-size.x / 2 + 0.15, -size.y / 2 + 0.25), 0.15, paint);
    canvas.drawCircle(Offset(-size.x / 2 + 0.15, size.y / 2 - 0.25), 0.15, paint);
  }
}
