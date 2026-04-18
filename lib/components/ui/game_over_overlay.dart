import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../game/bus_simulator_game.dart';
import '../../state/game_providers.dart';
import '../../state/game_state.dart';

class GameOverOverlay extends ConsumerWidget {
  const GameOverOverlay({super.key, required this.game});
  final BusSimulatorGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameStateProvider);
    final crashed = state.status == GameStatus.gameOver;
    final title = crashed ? 'Crashed!' : 'Route Complete';
    final accent = crashed ? AppTheme.danger : AppTheme.success;

    return Container(
      color: Colors.black.withOpacity(0.75),
      alignment: Alignment.center,
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              crashed
                  ? Icons.car_crash_rounded
                  : Icons.emoji_events_rounded,
              color: accent,
              size: 72,
            ),
            const SizedBox(height: 12),
            Text(title,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: accent,
                      fontSize: 32,
                    )),
            const SizedBox(height: 20),
            _stat('Distance',
                '${(state.distanceMeters / 1000).toStringAsFixed(2)} km'),
            _stat('Passengers delivered',
                '${state.passengersOnboard}'),
            _stat('Score', '${state.score}'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Play again',
                    style: TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 16)),
                onPressed: () {
                  game.overlays.remove('gameOver');
                  game.restart();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: Colors.white70)),
            Text(v,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      );
}
