import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_theme.dart';
import 'game_screen.dart';
import 'route_editor_screen.dart';

/// The home screen shown after the splash. Offers drive / edit / settings.
class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Row(
          children: [
            // Left: title + tagline
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black,
                      AppTheme.accent.withOpacity(0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.accent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'v0.1',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'BUS\nSIMULATOR',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 76,
                        fontWeight: FontWeight.w900,
                        height: 0.95,
                        letterSpacing: 2,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Drive the route. Pick up passengers.\nDon\'t crash. Don\'t run out of fuel.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.videogame_asset_rounded,
                            color: Colors.white.withOpacity(0.4), size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Touch / Keyboard / Gamepad supported',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Right: action buttons
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MenuAction(
                      label: 'DRIVE',
                      sub: 'Start the route',
                      icon: Icons.directions_bus_filled_rounded,
                      color: AppTheme.success,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GameScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _MenuAction(
                      label: 'ROUTE EDITOR',
                      sub: 'Place stops, signs, obstacles',
                      icon: Icons.edit_location_alt_rounded,
                      color: AppTheme.accent,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RouteEditorScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _MenuAction(
                      label: 'SETTINGS',
                      sub: 'Audio, haptics, controls',
                      icon: Icons.tune_rounded,
                      color: Colors.white24,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Settings coming soon'),
                            duration: Duration(milliseconds: 700),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _MenuAction(
                      label: 'QUIT',
                      sub: '',
                      icon: Icons.exit_to_app_rounded,
                      color: AppTheme.danger,
                      destructive: true,
                      onTap: () => SystemNavigator.pop(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuAction extends StatefulWidget {
  const _MenuAction({
    required this.label,
    required this.sub,
    required this.icon,
    required this.color,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final String sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool destructive;

  @override
  State<_MenuAction> createState() => _MenuActionState();
}

class _MenuActionState extends State<_MenuAction> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: _hover ? widget.color : Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.color.withOpacity(_hover ? 1 : 0.4),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(widget.icon,
                  color: _hover
                      ? (widget.destructive ? Colors.white : Colors.black)
                      : widget.color,
                  size: 28),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.label,
                      style: TextStyle(
                        color: _hover
                            ? (widget.destructive
                                ? Colors.white
                                : Colors.black)
                            : Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      )),
                  if (widget.sub.isNotEmpty)
                    Text(widget.sub,
                        style: TextStyle(
                          color: _hover
                              ? (widget.destructive
                                  ? Colors.white70
                                  : Colors.black87)
                              : Colors.white54,
                          fontSize: 12,
                        )),
                ],
              ),
              const Spacer(),
              Icon(Icons.chevron_right_rounded,
                  color: _hover
                      ? (widget.destructive ? Colors.white : Colors.black)
                      : Colors.white38),
            ],
          ),
        ),
      ),
    );
  }
}
