import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/colors.dart';
import '../core/theme/text_styles.dart';
import '../core/constants/api_constants.dart';

class MovieCard extends StatefulWidget {
  final String title;
  final String? posterPath;
  final double rating;
  final bool isDark;
  final String heroTag;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const MovieCard({
    super.key,
    required this.title,
    this.posterPath,
    this.rating = 0.0,
    required this.isDark,
    required this.heroTag,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<MovieCard> createState() => _MovieCardState();
}

class _MovieCardState extends State<MovieCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late AnimationController _hoverController;
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    _hoverController.dispose();
    super.dispose();
  }

  void _onEnter(PointerEnterEvent _) {
    setState(() => _isHovered = true);
    _hoverController.forward();
    HapticFeedback.selectionClick();
  }

  void _onExit(PointerExitEvent _) {
    setState(() => _isHovered = false);
    _hoverController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final url = ApiConstants.posterUrl(widget.posterPath);

    return MouseRegion(
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPressStart: widget.onLongPress != null
            ? (_) {
                HapticFeedback.mediumImpact();
                widget.onLongPress?.call();
              }
            : null,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedBuilder(
          animation: _hoverController,
          builder: (context, child) {
            final lift = -6.0 * _hoverController.value;
            return AnimatedScale(
              scale: _isPressed
                  ? 0.96
                  : (1.0 + 0.04 * _hoverController.value),
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOutBack,
              child: Transform.translate(
                offset: Offset(0, lift),
                child: Transform.rotate(
                  angle: -0.02 * _hoverController.value,
                  child: child,
                ),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: widget.heroTag,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          bottomRight: Radius.circular(12),
                        ),
                        child: Image.network(
                          url,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, _, _) => Container(
                            color: widget.isDark ? AppColors.surface : AppColors.lightSurface,
                            child: const Center(
                              child: Icon(Icons.movie_rounded, size: 32, color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _hoverController,
                      builder: (context, _) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(4),
                              bottomRight: Radius.circular(12),
                            ),
                            boxShadow: _isHovered
                                ? [
                                    BoxShadow(
                                      color: AppColors.accentRed.withValues(alpha: 0.28),
                                      blurRadius: 22,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : const [],
                          ),
                        );
                      },
                    ),
                    AnimatedBuilder(
                      animation: _hoverController,
                      builder: (context, _) {
                        return AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: _isHovered ? 1.0 : 0.0,
                          child: Container(
                            decoration: const BoxDecoration(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(4),
                                bottomRight: Radius.circular(12),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.center,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0x99000000)],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    Center(
                      child: AnimatedBuilder(
                        animation: _hoverController,
                        builder: (context, _) {
                          return Opacity(
                            opacity: _isHovered ? 1.0 : 0.0,
                            child: AnimatedScale(
                              scale: _isHovered ? 1.0 : 0.6,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutBack,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.accentRed,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: widget.isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (widget.rating > 0) ...[
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: AppColors.warning, size: 14),
                    const SizedBox(width: 2),
                    Text(
                      widget.rating.toStringAsFixed(1),
                      style: AppTextStyles.mono(color: AppColors.warning, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
