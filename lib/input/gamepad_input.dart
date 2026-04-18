import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/game_providers.dart';
import '../state/game_state.dart';
import '../state/input_state.dart';

/// Gamepad support.
///
/// Flutter doesn't ship a first-party gamepad API yet, so we read gamepad
/// buttons via [HardwareKeyboard] — on Android/Windows/macOS the system
/// forwards analog triggers and D-pad as logical keys when a controller is
/// connected. For analog sticks we use [GamepadEvent]-mapped keys too.
///
/// This keeps us dependency-free. If you need true analog stick values,
/// swap this component out for a package like `gamepads` or
/// `flutter_joystick` — the component API stays the same (write into
/// [inputStateProvider]).
class GamepadInputComponent extends Component {
  GamepadInputComponent({required this.ref});
  final WidgetRef ref;

  bool _attached = false;

  // D-pad / stick proxy state.
  bool _up = false;
  bool _down = false;
  bool _left = false;
  bool _right = false;
  bool _a = false;           // horn
  bool _b = false;           // gear cycle
  bool _l2 = false;          // brake
  bool _r2 = false;          // throttle

  @override
  void onMount() {
    super.onMount();
    HardwareKeyboard.instance.addHandler(_onKey);
    _attached = true;
  }

  @override
  void onRemove() {
    if (_attached) HardwareKeyboard.instance.removeHandler(_onKey);
    super.onRemove();
  }

  bool _onKey(KeyEvent event) {
    final pressed = event is KeyDownEvent || event is KeyRepeatEvent;
    switch (event.logicalKey) {
      // D-pad on most controllers maps to arrow keys.
      case LogicalKeyboardKey.gameButtonDpadUp:
        _up = pressed;
        break;
      case LogicalKeyboardKey.gameButtonDpadDown:
        _down = pressed;
        break;
      case LogicalKeyboardKey.gameButtonDpadLeft:
        _left = pressed;
        break;
      case LogicalKeyboardKey.gameButtonDpadRight:
        _right = pressed;
        break;

      case LogicalKeyboardKey.gameButtonA:
        _a = pressed;
        if (pressed) ref.read(inputStateProvider.notifier).setHorn(true);
        if (!pressed) ref.read(inputStateProvider.notifier).setHorn(false);
        break;
      case LogicalKeyboardKey.gameButtonB:
        _b = pressed;
        if (pressed) _cycleGear();
        break;

      // Triggers (L2/R2). Some platforms map to gameButtonLeft2/Right2.
      case LogicalKeyboardKey.gameButtonLeft2:
        _l2 = pressed;
        break;
      case LogicalKeyboardKey.gameButtonRight2:
        _r2 = pressed;
        break;

      default:
        return false;
    }
    return false; // let other handlers see the event too
  }

  void _cycleGear() {
    final current = ref.read(gameStateProvider).gear;
    final next = switch (current) {
      Gear.neutral => Gear.drive,
      Gear.drive => Gear.reverse,
      Gear.reverse => Gear.neutral,
    };
    ref.read(gameStateProvider.notifier).setGear(next);
  }

  @override
  void update(double dt) {
    super.update(dt);

    // We don't overwrite throttle/brake/steer if the player is using
    // touch/keyboard — only set when a pad input is actually active.
    final anyPadInput = _up || _down || _left || _right || _l2 || _r2;
    if (!anyPadInput) return;

    final input = ref.read(inputStateProvider.notifier);
    input.setThrottle(_r2 || _up ? 1.0 : 0.0);
    input.setBrake(_l2 || _down ? 1.0 : 0.0);
    final steer = (_left ? -1.0 : 0.0) + (_right ? 1.0 : 0.0);
    input.setSteer(steer);

    if (kDebugMode && _a) {
      // Keeping the lint compiler happy; also useful for visual debugging.
    }
  }
}
