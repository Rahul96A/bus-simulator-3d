import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

enum TrafficSignType { speed30, speed50, speed80, stop, busStop, yield }

/// Purely visual — no physics. Used to communicate speed limits or upcoming
/// stops. For a richer simulation you could mount a sensor fixture here and
/// penalise the player for speeding past.
class TrafficSign extends PositionComponent {
  TrafficSign({required Vector2 position, required this.type})
      : super(position: position, anchor: Anchor.center);

  final TrafficSignType type;

  @override
  void render(Canvas canvas) {
    // Post
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(0, 0.6), width: 0.12, height: 1.4),
      Paint()..color = const Color(0xFF555555),
    );

    switch (type) {
      case TrafficSignType.speed30:
      case TrafficSignType.speed50:
      case TrafficSignType.speed80:
        _drawSpeedLimit(canvas, _speedLimitText());
        break;
      case TrafficSignType.stop:
        _drawStop(canvas);
        break;
      case TrafficSignType.busStop:
        _drawBusStop(canvas);
        break;
      case TrafficSignType.yield:
        _drawYield(canvas);
        break;
    }
  }

  String _speedLimitText() => switch (type) {
        TrafficSignType.speed30 => '30',
        TrafficSignType.speed50 => '50',
        TrafficSignType.speed80 => '80',
        _ => '',
      };

  void _drawSpeedLimit(Canvas canvas, String text) {
    canvas.drawCircle(Offset.zero, 0.75, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset.zero,
      0.75,
      Paint()
        ..color = const Color(0xFFE53935)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.18,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 0.7,
          fontWeight: FontWeight.w900,
          fontFamily: 'Urbanist',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }

  void _drawStop(Canvas canvas) {
    // Regular octagon.
    final path = Path();
    const r = 0.8;
    for (var i = 0; i < 8; i++) {
      final a = (i / 8) * 2 * math.pi + math.pi / 8;
      final x = r * math.cos(a);
      final y = r * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFE53935));
    final tp = TextPainter(
      text: const TextSpan(
        text: 'STOP',
        style: TextStyle(
          color: Colors.white,
          fontSize: 0.45,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }

  void _drawBusStop(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 1.4, height: 1.2),
        const Radius.circular(0.15),
      ),
      Paint()..color = const Color(0xFF1976D2),
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: 'BUS',
        style: TextStyle(
          color: Colors.white,
          fontSize: 0.45,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }

  void _drawYield(Canvas canvas) {
    final path = Path()
      ..moveTo(0, -0.9)
      ..lineTo(0.9, 0.6)
      ..lineTo(-0.9, 0.6)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE53935)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.15,
    );
  }
}
