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
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = ApiConstants.posterUrl(widget.posterPath);

    return GestureDetector(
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
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutBack,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Hero(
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
    );
  }
}
