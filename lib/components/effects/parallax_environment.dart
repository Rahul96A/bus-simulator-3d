import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/parallax.dart';
import 'package:flutter/material.dart';

import '../../core/game_config.dart';

/// Multi-layer parallax that sits behind the world to sell the illusion of a
/// route flying past. Layers are ordered far -> near with increasing velocity.
///
/// Designed to be cheap on mid-range phones:
///   * Uses image tiling rather than spawning per-object components.
///   * Runs on the camera's [Viewport] so it never contributes to physics.
class ParallaxEnvironment extends Component {
  ParallaxComponent? _parallax;

  @override
  Future<void> onLoad() async {
    try {
      _parallax = await ParallaxComponent.load(
        _layers,
        baseVelocity: Vector2(GameConfig.parallaxBaseSpeed, 0),
        velocityMultiplierDelta: Vector2(1.6, 1.0),
        repeat: ImageRepeat.repeat,
        fill: LayerFill.height,
      );
      await add(_parallax!);
    } catch (e) {
      // If assets are missing (e.g. early bring-up), draw a flat sky so the
      // rest of the world is still visible.
      debugPrint('[ParallaxEnvironment] assets missing, using fallback: $e');
      await add(_FallbackSky());
    }
  }

  static const _layers = <ParallaxImageData>[
    ParallaxImageData('environment/sky.png'),
    ParallaxImageData('environment/mountains_far.png'),
    ParallaxImageData('environment/hills_mid.png'),
    ParallaxImageData('environment/trees_near.png'),
  ];

  /// Scales parallax scrolling with the bus's forward speed.
  /// Called by [BusSimulatorGame] each frame.
  void setScrollSpeed(double speedKmh) {
    final p = _parallax;
    if (p == null) return;
    final normalised = (speedKmh / GameConfig.maxSpeedKmh).clamp(-1.5, 1.5);
    p.parallax?.baseVelocity
        .setValues(GameConfig.parallaxBaseSpeed * normalised, 0);
  }
}

class _FallbackSky extends Component with HasGameRef {
  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, gameRef.size.x, gameRef.size.y);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0E1A2B), Color(0xFF243447)],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }
}
