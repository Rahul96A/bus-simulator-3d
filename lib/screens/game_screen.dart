import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/bus_simulator_game.dart';
import '../components/ui/dashboard_overlay.dart';
import '../components/ui/pause_overlay.dart';
import '../components/ui/game_over_overlay.dart';
import '../components/ui/touch_controls_overlay.dart';

/// Hosts the Flame [GameWidget] and wires all overlays. Separated from
/// `main.dart` so the splash/menu can push it on the navigator stack and
/// pop back out without rebuilding the whole app.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late final BusSimulatorGame _game;

  @override
  void initState() {
    super.initState();
    _game = BusSimulatorGame(ref: ref);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GameWidget<BusSimulatorGame>(
        game: _game,
        overlayBuilderMap: {
          'dashboard': (_, game) => DashboardOverlay(game: game),
          'touchControls': (_, game) => TouchControlsOverlay(game: game),
          'pause': (_, game) => PauseOverlay(game: game),
          'gameOver': (_, game) => GameOverOverlay(game: game),
        },
        initialActiveOverlays: const ['dashboard', 'touchControls'],
        loadingBuilder: (_) => const Center(
          child: CircularProgressIndicator(color: Colors.amber),
        ),
        errorBuilder: (_, error) => Center(
          child: Text(
            'Failed to boot game:\n$error',
            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ),
    );
  }
}
