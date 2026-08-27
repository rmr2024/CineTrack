import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'package:provider/provider.dart';
import '../../core/theme/colors.dart';
import '../../providers/theme_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _controller.forward();

    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FilmClipPath()
                .animate()
                .scale(
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1, 1),
                  curve: Curves.easeOutBack,
                  duration: 800.ms,
                )
                .fadeIn(duration: 600.ms),
            const SizedBox(height: 24),
            Text(
              'CineTrack',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: textColor,
              ),
            )
                .animate()
                .fadeIn(delay: 400.ms, duration: 600.ms)
                .slideY(begin: 0.3, end: 0, delay: 400.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 8),
            Text(
              'Your cinema journey',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.5,
                color: textColor.withValues(alpha: 0.5),
              ),
            ).animate().fadeIn(delay: 700.ms, duration: 600.ms),
          ],
        ),
      ),
    );
  }
}

class _FilmClipPath extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _FilmStripClipper(),
      child: Container(
        width: 80,
        height: 80,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.accentRed, Color(0xFFFF6B6B)],
          ),
        ),
      ),
    );
  }
}

class _FilmStripClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    final notchSize = w * 0.12;

    path.moveTo(w * 0.15, 0);
    path.lineTo(w * 0.85, 0);
    path.lineTo(w, h * 0.15);
    path.lineTo(w, h * 0.35);
    path.lineTo(w - notchSize, h * 0.35);
    path.lineTo(w - notchSize, h * 0.45);
    path.lineTo(w, h * 0.45);
    path.lineTo(w, h * 0.85);
    path.lineTo(w * 0.85, h);
    path.lineTo(w * 0.15, h);
    path.lineTo(0, h * 0.85);
    path.lineTo(0, h * 0.65);
    path.lineTo(notchSize, h * 0.65);
    path.lineTo(notchSize, h * 0.55);
    path.lineTo(0, h * 0.55);
    path.lineTo(0, h * 0.15);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
