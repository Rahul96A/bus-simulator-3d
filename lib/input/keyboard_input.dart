import 'package:flame/components.dart';
import 'package:flame/input.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/game_state.dart';
import '../state/game_providers.dart';
import '../state/input_state.dart';

/// Listens to keyboard events (useful on web & desktop) and writes them into
/// the [inputStateProvider], just like the touch overlay does. The bus
/// controller only ever reads from the provider — it has no idea whether
/// input came from a finger or a WASD key.
class KeyboardInputComponent extends Component with KeyboardHandler {
  KeyboardInputComponent({required this.ref});
  final WidgetRef ref;

  bool _up = false;
  bool _down = false;
  bool _left = false;
  bool _right = false;
  bool _space = false;

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _up = keysPressed.contains(LogicalKeyboardKey.arrowUp) ||
        keysPressed.contains(LogicalKeyboardKey.keyW);
    _down = keysPressed.contains(LogicalKeyboardKey.arrowDown) ||
        keysPressed.contains(LogicalKeyboardKey.keyS);
    _left = keysPressed.contains(LogicalKeyboardKey.arrowLeft) ||
        keysPressed.contains(LogicalKeyboardKey.keyA);
    _right = keysPressed.contains(LogicalKeyboardKey.arrowRight) ||
        keysPressed.contains(LogicalKeyboardKey.keyD);
    _space = keysPressed.contains(LogicalKeyboardKey.space);

    // One-shot keys.
    if (event is KeyDownEvent) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.keyH:
          ref.read(inputStateProvider.notifier).setHorn(true);
          break;
        case LogicalKeyboardKey.keyR:
          ref
              .read(gameStateProvider.notifier)
              .setGear(Gear.reverse);
          break;
        case LogicalKeyboardKey.keyF:
          ref
              .read(gameStateProvider.notifier)
              .setGear(Gear.drive);
          break;
        case LogicalKeyboardKey.keyN:
          ref
              .read(gameStateProvider.notifier)
              .setGear(Gear.neutral);
          break;
        case LogicalKeyboardKey.escape:
          // Let the host game handle pause via its overlay button instead.
          break;
      }
    }
    if (event is KeyUpEvent) {
      if (event.logicalKey == LogicalKeyboardKey.keyH) {
        ref.read(inputStateProvider.notifier).setHorn(false);
      }
    }
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final input = ref.read(inputStateProvider.notifier);
    input.setThrottle(_up ? 1.0 : 0.0);
    input.setBrake(_down ? 1.0 : 0.0);
    input.setHandbrake(_space);
    final steer = (_left ? -1.0 : 0.0) + (_right ? 1.0 : 0.0);
    input.setSteer(steer);
  }
}
