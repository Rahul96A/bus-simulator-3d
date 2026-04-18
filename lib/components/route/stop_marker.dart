import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../bus/bus.dart';

/// A zone that rewards the player for stopping within it. Implemented as
/// a *sensor* fixture so the bus can enter/exit without a physical collision.
class StopMarker extends BodyComponent {
  StopMarker({
    required Vector2 position,
    required this.name,
    required this.passengers,
    required this.onBusEnter,
  })  : _initialPos = position.clone(),
        super(renderBody: false);

  final Vector2 _initialPos;
  final String name;
  final int passengers;
  final void Function(StopMarker stop) onBusEnter;

  bool _triggered = false;

  @override
  Body createBody() {
    final shape = CircleShape()..radius = 3.0;
    final fixtureDef = FixtureDef(shape)
      ..isSensor = true
      ..userData = this;
    final bodyDef = BodyDef()
      ..type = BodyType.static
      ..position = _initialPos;
    return world.createBody(bodyDef)..createFixture(fixtureDef);
  }

  @override
  Future<void> onLoad() async {
    await add(_StopVisual(name: name));
  }

  @override
  void beginContact(Object other, Contact contact) {
    if (_triggered) return;
    if (other is Bus) {
      _triggered = true;
      onBusEnter(this);
    }
  }
}

class _StopVisual extends PositionComponent {
  _StopVisual({required this.name});
  final String name;

  double _pulse = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _pulse += dt;
  }

  @override
  void render(Canvas canvas) {
    final glow = 0.5 + 0.5 * (0.5 + 0.5 * (_pulse % 2 - 1).abs());
    canvas.drawCircle(
      Offset.zero,
      3.0,
      Paint()
        ..color = const Color(0x4443A047)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset.zero,
      3.0,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF43A047),
          const Color(0xFFB9F6CA),
          glow,
        )!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.15,
    );
    // Pin label
    final tp = TextPainter(
      text: TextSpan(
        text: name,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 0.9,
          fontFamily: 'Urbanist',
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -4.5));
  }
}
