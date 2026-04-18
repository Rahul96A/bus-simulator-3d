import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

/// A straight road slab between two points, with static side-barrier
/// physics bodies so the bus can collide with the kerb.
///
/// Visually it's just two coloured quads (tarmac + centre line). For a real
/// game you'd swap in a tiled road texture — the API stays the same.
class RoadSegment extends Component {
  RoadSegment({required this.start, required this.end, required this.width});

  final Vector2 start;
  final Vector2 end;
  final double width;

  late final _RoadVisual _visual;

  @override
  Future<void> onLoad() async {
    _visual = _RoadVisual(start: start, end: end, width: width);
    await add(_visual);

    // Create two barrier bodies (left + right) as static edges.
    await add(_RoadBarrier(start: start, end: end, width: width, side: 1));
    await add(_RoadBarrier(start: start, end: end, width: width, side: -1));
  }
}

class _RoadVisual extends PositionComponent {
  _RoadVisual({required this.start, required this.end, required this.width});

  final Vector2 start;
  final Vector2 end;
  final double width;

  @override
  void render(Canvas canvas) {
    final dir = (end - start);
    final len = dir.length;
    if (len == 0) return;
    final angle = math.atan2(dir.y, dir.x);

    canvas.save();
    canvas.translate(start.x, start.y);
    canvas.rotate(angle);

    // Tarmac
    canvas.drawRect(
      Rect.fromLTWH(0, -width / 2, len, width),
      Paint()..color = const Color(0xFF2B2F36),
    );
    // Kerbs
    canvas.drawRect(
      Rect.fromLTWH(0, -width / 2 - 0.15, len, 0.3),
      Paint()..color = const Color(0xFF6E6E6E),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, width / 2 - 0.15, len, 0.3),
      Paint()..color = const Color(0xFF6E6E6E),
    );
    // Dashed centre line
    final dashPaint = Paint()..color = const Color(0xFFE8C547);
    const dashLen = 1.5;
    const dashGap = 1.2;
    var x = 0.0;
    while (x < len) {
      canvas.drawRect(Rect.fromLTWH(x, -0.1, dashLen, 0.2), dashPaint);
      x += dashLen + dashGap;
    }
    canvas.restore();
  }
}

class _RoadBarrier extends BodyComponent {
  _RoadBarrier({
    required this.start,
    required this.end,
    required this.width,
    required this.side, // +1 = right, -1 = left
  }) : super(renderBody: false);

  final Vector2 start;
  final Vector2 end;
  final double width;
  final int side;

  @override
  Body createBody() {
    final dir = (end - start).normalized();
    final normal = Vector2(-dir.y, dir.x) * (width / 2) * side.toDouble();
    final bodyDef = BodyDef()..type = BodyType.static;
    final body = world.createBody(bodyDef);
    final shape = EdgeShape()..set(start + normal, end + normal);
    body.createFixture(FixtureDef(shape)
      ..friction = 0.3
      ..restitution = 0.0
      ..userData = this);
    return body;
  }
}
