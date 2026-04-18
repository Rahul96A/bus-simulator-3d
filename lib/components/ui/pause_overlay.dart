import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../game/bus_simulator_game.dart';

class PauseOverlay extends ConsumerWidget {
  const PauseOverlay({super.key, required this.game});
  final BusSimulatorGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: Colors.black.withOpacity(0.65),
      alignment: Alignment.center,
      child: Container(
        width: 360,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.panelBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.pause_circle_filled,
                color: AppTheme.accent, size: 56),
            const SizedBox(height: 10),
            Text('Paused',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 34,
                    )),
            const SizedBox(height: 20),
            _MenuButton(
              icon: Icons.play_arrow_rounded,
              label: 'Resume',
              onTap: game.resumeGame,
            ),
            _MenuButton(
              icon: Icons.refresh_rounded,
              label: 'Restart',
              onTap: () async {
                HapticFeedback.mediumImpact();
                await game.restart();
              },
            ),
            _MenuButton(
              icon: Icons.settings_rounded,
              label: 'Settings',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Settings coming soon'),
                    duration: Duration(milliseconds: 700),
                  ),
                );
              },
            ),
            _MenuButton(
              icon: Icons.exit_to_app_rounded,
              label: 'Quit',
              destructive: true,
              onTap: () => SystemNavigator.pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppTheme.danger : Colors.white;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.panelBorder),
          ),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              const Spacer(),
              Icon(Icons.chevron_right, color: color.withOpacity(0.6)),
            ],
          ),
        ),
      ),
    );
  }
}
