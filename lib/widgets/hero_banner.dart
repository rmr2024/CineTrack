import 'package:flutter/material.dart';

import '../core/theme/colors.dart';

class HeroBanner extends StatelessWidget {
  final String? backdropPath;
  final Widget child;
  final double height;

  const HeroBanner({
    super.key,
    this.backdropPath,
    required this.child,
    this.height = 300,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (backdropPath != null)
            Image.network(
              'https://image.tmdb.org/t/p/w780$backdropPath',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: AppColors.surface,
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0xCC0B0B0D),
                ],
                stops: [0.3, 1.0],
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: child,
          ),
        ],
      ),
    );
  }
}
