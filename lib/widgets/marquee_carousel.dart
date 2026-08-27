import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/constants/api_constants.dart';
import '../core/constants/route_names.dart';

/// A horizontally auto-scrolling marquee of movie posters, paused on hover /
/// touch. Cards gently scale and tilt when hovered, mimicking a living
/// recommendation shelf.
class MarqueeCarousel extends StatefulWidget {
  final List<MarqueeItem> items;
  final bool isDark;
  final double cardWidth;
  final double cardHeight;

  const MarqueeCarousel({
    super.key,
    required this.items,
    required this.isDark,
    this.cardWidth = 200,
    this.cardHeight = 120,
  });

  @override
  State<MarqueeCarousel> createState() => _MarqueeCarouselState();
}

class MarqueeItem {
  final int id;
  final String title;
  final String? posterPath;
  final String? tagline;
  final double rating;

  const MarqueeItem({
    required this.id,
    required this.title,
    this.posterPath,
    this.tagline,
    this.rating = 0.0,
  });
}

class _MarqueeCarouselState extends State<MarqueeCarousel>
    with SingleTickerProviderStateMixin {
  final ScrollController _controller = ScrollController();
  late final AnimationController _ticker;
  double _offset = 0;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    )..addListener(_onTick);
    _ticker.repeat();
  }

  void _onTick() {
    if (_paused || !mounted || !_controller.hasClients) return;
    final maxExtent = _controller.position.maxScrollExtent;
    if (maxExtent <= 0) return;
    _offset += 0.6;
    if (_offset >= maxExtent) _offset = 0;
    _controller.jumpTo(_offset);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _paused = true),
      onExit: (_) => setState(() => _paused = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _paused = true),
        onPointerUp: (_) => setState(() => _paused = false),
        child: SizedBox(
          height: widget.cardHeight + 24,
          child: ListView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: widget.items
                .map((item) => _MarqueePoster(item: item, isDark: widget.isDark))
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _MarqueePoster extends StatefulWidget {
  final MarqueeItem item;
  final bool isDark;

  const _MarqueePoster({required this.item, required this.isDark});

  @override
  State<_MarqueePoster> createState() => _MarqueePosterState();
}

class _MarqueePosterState extends State<_MarqueePoster> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final url = ApiConstants.backdropUrl(widget.item.posterPath, size: 'w500');

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          Navigator.pushNamed(
            context,
            RouteNames.movieDetails,
            arguments: {'movieId': widget.item.id},
          );
        },
        child: AnimatedScale(
          scale: _hovered ? 1.06 : 1.0,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutBack,
          child: Container(
            width: 200,
            height: 128,
            margin: const EdgeInsets.only(right: 14),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomRight: Radius.circular(12),
                  ),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: widget.isDark
                          ? AppColors.surface
                          : AppColors.lightSurface,
                      child: const Center(
                        child: Icon(Icons.movie_rounded,
                            size: 32, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: _hovered ? 0.95 : 0.6),
                        Colors.transparent,
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      bottomRight: Radius.circular(12),
                    ),
                    boxShadow: _hovered
                        ? [
                            BoxShadow(
                              color: AppColors.accentRed.withValues(alpha: 0.3),
                              blurRadius: 22,
                              spreadRadius: 1,
                            ),
                          ]
                        : const [],
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (widget.item.tagline != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.item.tagline!,
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (widget.item.rating > 0) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: AppColors.warning, size: 14),
                            const SizedBox(width: 2),
                            Text(
                              widget.item.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
