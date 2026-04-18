import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/input_state.dart';

/// Reusable pill-shaped pedal button. Fires continuous updates through the
/// provider so the physics sees a smooth 0→1 ramp on press.
class PedalButton extends ConsumerStatefulWidget {
  const PedalButton({
    super.key,
    required this.label,
    required this.color,
    required this.onValue,
  });

  final String label;
  final Color color;

  /// Callback receives 0.0 .. 1.0 based on press state.
  final void Function(double value) onValue;

  @override
  ConsumerState<PedalButton> createState() => _PedalButtonState();
}

class _PedalButtonState extends ConsumerState<PedalButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onValue(1.0);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onValue(0.0);
      },
      onTapCancel: () {
        setState(() => _pressed = false);
        widget.onValue(0.0);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _pressed
              ? widget.color
              : widget.color.withOpacity(0.55),
          boxShadow: [
            if (!_pressed)
              BoxShadow(
                color: widget.color.withOpacity(0.6),
                blurRadius: 16,
                spreadRadius: 1,
              ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          widget.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Simple horizontal drag strip — returns a value in [-1, 1] that represents
/// how far the player has dragged from the strip's center. Great for a
/// steering wheel replacement that works one-handed.
class SteeringStrip extends ConsumerStatefulWidget {
  const SteeringStrip({super.key});

  @override
  ConsumerState<SteeringStrip> createState() => _SteeringStripState();
}

class _SteeringStripState extends ConsumerState<SteeringStrip> {
  double _current = 0;
  double? _dragStartDx;
  static const double _stripWidth = 260;
  static const double _sensitivity = 1.6;

  void _set(double v) {
    setState(() => _current = v);
    ref.read(inputStateProvider.notifier).setSteer(v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (d) => _dragStartDx = d.localPosition.dx,
      onHorizontalDragUpdate: (d) {
        final delta = (d.localPosition.dx - (_dragStartDx ?? 0)) / _stripWidth;
        _set((delta * _sensitivity).clamp(-1.0, 1.0));
      },
      onHorizontalDragEnd: (_) => _set(0),
      onHorizontalDragCancel: () => _set(0),
      child: SizedBox(
        width: _stripWidth,
        height: 64,
        child: CustomPaint(painter: _StripPainter(value: _current)),
      ),
    );
  }
}

class _StripPainter extends CustomPainter {
  _StripPainter({required this.value});
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0x88101418);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(32)),
      bg,
    );

    // Centre tick
    final tick = Paint()..color = Colors.white24;
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 1, 8, 2, size.height - 16),
      tick,
    );

    // Indicator
    final x = size.width / 2 + value * (size.width / 2 - 28);
    final indicator = Paint()..color = const Color(0xFFFFC107);
    canvas.drawCircle(Offset(x, size.height / 2), 18, indicator);

    // Text label
    final tp = TextPainter(
      text: const TextSpan(
        text: 'STEER',
        style: TextStyle(
          color: Colors.white54,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(12, size.height - tp.height - 4));
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.value != value;
}
