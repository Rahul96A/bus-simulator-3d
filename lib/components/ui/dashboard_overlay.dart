import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/game_config.dart';
import '../../game/bus_simulator_game.dart';
import '../../state/game_providers.dart';
import '../../state/game_state.dart';

/// The main HUD drawn on top of the Flame canvas. Lives as a regular
/// Flutter widget so accessibility (text scaling, high-contrast) works
/// out of the box.
class DashboardOverlay extends ConsumerWidget {
  const DashboardOverlay({super.key, required this.game});
  final BusSimulatorGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameStateProvider);
    return SafeArea(
      child: Stack(
        children: [
          // Top bar: score + stops
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Row(
              children: [
                _InfoChip(
                    label: 'NEXT',
                    value: state.nextStopName,
                    icon: Icons.place_outlined),
                const SizedBox(width: 12),
                _InfoChip(
                    label: 'PASSENGERS',
                    value:
                        '${state.passengersOnboard}/${state.passengersOnboard + state.passengersRemaining}',
                    icon: Icons.people_alt_outlined),
                const Spacer(),
                _InfoChip(
                    label: 'SCORE',
                    value: state.score.toString(),
                    icon: Icons.emoji_events_outlined),
                const SizedBox(width: 12),
                _IconButton(
                  icon: Icons.pause_rounded,
                  onTap: game.pauseGame,
                ),
              ],
            ),
          ),

          // Bottom-left: speedometer
          Positioned(
            left: 16,
            bottom: 16,
            child: _Speedometer(
              speedKmh: state.speedKmh.abs(),
              maxKmh: GameConfig.maxSpeedKmh,
              gear: state.gear,
            ),
          ),

          // Bottom-right: fuel / distance
          Positioned(
            right: 16,
            bottom: 16,
            child: _FuelAndOdo(state: state),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.panelBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.accent, size: 18),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  )),
              Text(value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppTheme.panel,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.panelBorder),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _Speedometer extends StatelessWidget {
  const _Speedometer({
    required this.speedKmh,
    required this.maxKmh,
    required this.gear,
  });

  final double speedKmh;
  final double maxKmh;
  final Gear gear;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      height: 180,
      decoration: BoxDecoration(
        color: AppTheme.panel,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.panelBorder, width: 2),
      ),
      child: CustomPaint(
        painter: _SpeedoDialPainter(value: speedKmh / maxKmh),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                speedKmh.toStringAsFixed(0),
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 48,
                      color: speedKmh > maxKmh * 0.85
                          ? AppTheme.danger
                          : Colors.white,
                    ),
              ),
              const Text('km/h',
                  style: TextStyle(color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 6),
              _GearBadge(gear: gear),
            ],
          ),
        ),
      ),
    );
  }
}

class _GearBadge extends StatelessWidget {
  const _GearBadge({required this.gear});
  final Gear gear;

  @override
  Widget build(BuildContext context) {
    final label = switch (gear) {
      Gear.drive => 'D',
      Gear.reverse => 'R',
      Gear.neutral => 'N',
    };
    final color = switch (gear) {
      Gear.drive => AppTheme.success,
      Gear.reverse => AppTheme.danger,
      Gear.neutral => Colors.white70,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w900, fontSize: 14)),
    );
  }
}

class _SpeedoDialPainter extends CustomPainter {
  _SpeedoDialPainter({required this.value});
  final double value; // 0..1

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 6;

    const startAngle = math.pi * 0.75;
    const sweep = math.pi * 1.5;

    final bgPaint = Paint()
      ..color = Colors.white10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweep,
      false,
      bgPaint,
    );

    final v = value.clamp(0.0, 1.0);
    final valuePaint = Paint()
      ..shader = const SweepGradient(
        colors: [AppTheme.success, AppTheme.accent, AppTheme.danger],
        stops: [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweep * v,
      false,
      valuePaint,
    );

    // Tick marks
    final tickPaint = Paint()..color = Colors.white24;
    for (var i = 0; i <= 10; i++) {
      final a = startAngle + sweep * (i / 10);
      final p1 = center + Offset(math.cos(a) * (radius - 10), math.sin(a) * (radius - 10));
      final p2 = center + Offset(math.cos(a) * (radius - 2), math.sin(a) * (radius - 2));
      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedoDialPainter old) => old.value != value;
}

class _FuelAndOdo extends StatelessWidget {
  const _FuelAndOdo({required this.state});
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final fuelRatio = state.fuelRatio;
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.panelBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('FUEL',
              style: TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fuelRatio,
              minHeight: 10,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation(
                fuelRatio < 0.2 ? AppTheme.danger : AppTheme.success,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _row('Distance',
              '${(state.distanceMeters / 1000).toStringAsFixed(2)} km'),
          _row('Throttle', '${(state.throttle * 100).toStringAsFixed(0)}%'),
          _row('Brake', '${(state.brake * 100).toStringAsFixed(0)}%'),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Text(k,
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
            const Spacer(),
            Text(v,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
