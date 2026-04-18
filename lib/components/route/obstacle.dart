import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../bus/bus.dart';

enum ObstacleType { cone, barrel, barrier }

/// A physical obstacle the bus can hit. Uses impulse magnitude at contact
/// time to tell the bus how hard the impact was — that's how the [Bus] knows
/// whether to shake, haptic-buzz, or end the run.
class Obstacle extends BodyComponent {
  Obstacle({
    required Vector2 position,
    required this.type,
  })  : _initialPos = position.clone(),
        super(renderBody: false);

  final Vector2 _initialPos;
  final ObstacleType type;

  @override
  Body createBody() {
    final shape = switch (type) {
      ObstacleType.cone => (CircleShape()..radius = 0.35),
      ObstacleType.barrel => (CircleShape()..radius = 0.55),
      ObstacleType.barrier => (PolygonShape()
        ..setAsBox(1.8, 0.4, Vector2.zero(), 0)),
    };
    final density = switch (type) {
      ObstacleType.cone => 0.3,
      ObstacleType.barrel => 2.0,
      ObstacleType.barrier => 80.0, // effectively immovable
    };
    final body = world.createBody(
      BodyDef()
        ..type = type == ObstacleType.barrier
            ? BodyType.static
            : BodyType.dynamic
        ..position = _initialPos
        ..linearDamping = 1.5
        ..angularDamping = 2.0,
    );
    body.createFixture(FixtureDef(shape)
      ..density = density
      ..friction = 0.6
      ..restitution = 0.1
      ..userData = this);
    return body;
  }

  @override
  void postSolve(Object other, Contact contact, ContactImpulse impulse) {
    if (other is! Bus) return;
    final maxImpulse = impulse.normalImpulses
        .fold<double>(0, (p, v) => v.abs() > p ? v.abs() : p);
    final severity = (maxImpulse / 800).clamp(0.0, 1.0);
    other.onImpact(severity);
  }

  @override
  void render(Canvas canvas) {
    switch (type) {
      case ObstacleType.cone:
        final path = Path()
          ..moveTo(0, -0.6)
          ..lineTo(0.4, 0.4)
          ..lineTo(-0.4, 0.4)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFFFF7043));
        canvas.drawRect(
          Rect.fromCenter(center: const Offset(0, 0.1), width: 0.7, height: 0.12),
          Paint()..color = Colors.white,
        );
        break;
      case ObstacleType.barrel:
        canvas.drawCircle(
          Offset.zero,
          0.55,
          Paint()..color = const Color(0xFFE53935),
        );
        canvas.drawCircle(
          Offset.zero,
          0.55,
          Paint()
            ..color = Colors.black
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.08,
        );
        break;
      case ObstacleType.barrier:
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 3.6, height: 0.8),
          Paint()..color = const Color(0xFFFFC107),
        );
        // Diagonal stripes.
        final stripe = Paint()..color = Colors.black;
        for (var x = -1.6; x < 1.6; x += 0.5) {
          canvas.drawRect(
            Rect.fromLTWH(x, -0.4, 0.15, 0.8),
            stripe,
          );
        }
        break;
    }
  }
}
