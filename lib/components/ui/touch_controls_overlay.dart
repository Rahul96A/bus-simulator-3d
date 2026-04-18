import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../game/bus_simulator_game.dart';
import '../../input/touch_controls.dart';
import '../../state/game_providers.dart';
import '../../state/game_state.dart';
import '../../state/input_state.dart';

/// Touch-friendly pedals + horn + gear selector. Drawn beneath the dashboard
/// overlay so chips & speedometer still show through.
class TouchControlsOverlay extends ConsumerWidget {
  const TouchControlsOverlay({super.key, required this.game});
  final BusSimulatorGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final input = ref.read(inputStateProvider.notifier);
    final state = ref.watch(gameStateProvider);

    return SafeArea(
      child: Stack(
        children: [
          // Left side: steering strip
          Positioned(
            left: 210,
            bottom: 28,
            child: const SteeringStrip(),
          ),

          // Centre-bottom: gear selector
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _GearSelector(
                current: state.gear,
                onSelect: (g) {
                  ref.read(gameStateProvider.notifier).setGear(g);
                },
              ),
            ),
          ),

          // Right side: pedals + horn
          Positioned(
            right: 220,
            bottom: 28,
            child: Row(
              children: [
                PedalButton(
                  label: 'BRAKE',
                  color: AppTheme.danger,
                  onValue: input.setBrake,
                ),
                const SizedBox(width: 12),
                PedalButton(
                  label: 'GAS',
                  color: AppTheme.success,
                  onValue: input.setThrottle,
                ),
                const SizedBox(width: 12),
                _HornButton(onValue: input.setHorn),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GearSelector extends StatelessWidget {
  const _GearSelector({required this.current, required this.onSelect});
  final Gear current;
  final void Function(Gear) onSelect;

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, Gear gear, Color activeColor) {
      final selected = current == gear;
      return GestureDetector(
        onTap: () => onSelect(gear),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeColor : Colors.white10,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.black : Colors.white70,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              letterSpacing: 1,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppTheme.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.panelBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn('R', Gear.reverse, AppTheme.danger),
          const SizedBox(width: 4),
          btn('N', Gear.neutral, Colors.white70),
          const SizedBox(width: 4),
          btn('D', Gear.drive, AppTheme.success),
        ],
      ),
    );
  }
}

class _HornButton extends StatefulWidget {
  const _HornButton({required this.onValue});
  final void Function(bool pressed) onValue;

  @override
  State<_HornButton> createState() => _HornButtonState();
}

class _HornButtonState extends State<_HornButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onValue(true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onValue(false);
      },
      onTapCancel: () {
        setState(() => _pressed = false);
        widget.onValue(false);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _pressed
              ? AppTheme.accent
              : AppTheme.accent.withOpacity(0.4),
        ),
        child: const Icon(Icons.campaign, color: Colors.black, size: 32),
      ),
    );
  }
}
