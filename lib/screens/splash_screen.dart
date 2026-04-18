import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import 'main_menu_screen.dart';

/// Animated splash that shows the logo + a "loading headlights" animation
/// for ~1.5s before routing to [MainMenuScreen]. Purely Flutter widgets so
/// it's lightweight to preload before the Flame canvas kicks in.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();

    // When the animation completes, pop into the main menu.
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        HapticFeedback.selectionClick();
        Navigator.of(context).pushReplacement(_slideRoute(const MainMenuScreen()));
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Route _slideRoute(Widget page) => PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_ctrl.value);
          return Stack(
            fit: StackFit.expand,
            children: [
              // Sweeping headlight beams
              CustomPaint(painter: _HeadlightPainter(progress: t)),
              // Title
              Align(
                alignment: Alignment.center,
                child: Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'ROUTE 01',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'BUS SIMULATOR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 6,
                            fontFamily: 'Urbanist',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'A Flame-powered driving game',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 12,
                            letterSpacing: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Loading bar
              Positioned(
                left: 24,
                right: 24,
                bottom: 40,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _ctrl.value,
                    minHeight: 3,
                    backgroundColor: Colors.white12,
                    valueColor:
                        const AlwaysStoppedAnimation(AppTheme.accent),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeadlightPainter extends CustomPainter {
  _HeadlightPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.longestSide;
    final angle = -math.pi / 2 + math.sin(progress * math.pi) * 0.6;

    final beamPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.accent.withOpacity(0.25 * progress),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, beamPaint);

    // Sweeping wedge
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final wedge = Path()
      ..moveTo(0, 0)
      ..lineTo(-radius, -radius * 0.25)
      ..lineTo(-radius, radius * 0.25)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()..color = AppTheme.accent.withOpacity(0.08 * progress),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeadlightPainter old) =>
      old.progress != progress;
}
