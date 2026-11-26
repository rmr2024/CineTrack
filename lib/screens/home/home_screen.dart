import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/extensions.dart';
import '../../providers/diary_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/movie_provider.dart';
import '../../providers/theme_provider.dart';
import '../../data/seed/marquee_seed.dart';
import '../../widgets/poster_carousel.dart';
import '../../widgets/marquee_carousel.dart';
import '../../widgets/movie_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiaryProvider>().entries;
      context.read<StatsProvider>();
      final movieProvider = context.read<MovieProvider>();
      if (movieProvider.trending.isEmpty &&
          movieProvider.trendingState != ApiState.loading &&
          movieProvider.trendingState != ApiState.error) {
        movieProvider.loadTrending();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final profileName = context.watch<ProfileProvider>().name;
    final greeting = DateTime.now().greeting;
    final diaryProvider = context.watch<DiaryProvider>();
    final wishlistProvider = context.watch<WishlistProvider>();
    final statsProvider = context.watch<StatsProvider>();
    final movieProvider = context.watch<MovieProvider>();

    final marqueeItems = curatedMarquee
        .map(
          (m) => MarqueeItem(
            id: m.tmdbId,
            title: m.title,
            posterPath: m.backdropPath,
            tagline: m.tagline,
            rating: m.rating,
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting, $profileName',
                      style: AppTextStyles.headlineLarge(color: textColor),
                    ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.05),
                    const SizedBox(height: 4),
                    Text(
                      'What are you watching tonight?',
                      style: AppTextStyles.bodyMedium(color: textSecondary),
                    ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatChip(
                        label: 'Watched',
                        value: '${statsProvider.totalWatched}',
                        icon: Icons.movie_rounded,
                        isDark: isDark,
                      ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatChip(
                        label: 'Avg Rating',
                        value: statsProvider.averageRating.toStringAsFixed(1),
                        icon: Icons.star_rounded,
                        isDark: isDark,
                      ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.1),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatChip(
                        label: 'Wishlist',
                        value: '${wishlistProvider.count}',
                        icon: Icons.favorite_rounded,
                        isDark: isDark,
                      ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatChip(
                        label: 'This Month',
                        value: '${statsProvider.thisMonthCount}',
                        icon: Icons.calendar_today_rounded,
                        isDark: isDark,
                      ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.1),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'RECOMMENDED FOR YOU',
                        style: AppTextStyles.label(color: textSecondary),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(
                          context, RouteNames.discovery),
                      child: Row(
                        children: [
                          Text(
                            'SEE ALL',
                            style: AppTextStyles.label(color: AppColors.accentRed),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.arrow_forward_ios_rounded,
                              size: 12, color: AppColors.accentRed),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: MarqueeCarousel(
                items: marqueeItems,
                isDark: isDark,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Text(
                  'RECENTLY WATCHED',
                  style: AppTextStyles.label(color: textSecondary),
                ),
              ),
            ),
            if (diaryProvider.recentlyWatched.isNotEmpty)
              SliverToBoxAdapter(
                child: PosterCarousel(
                  items: diaryProvider.recentlyWatched.map((e) => CarouselItem(
                    id: e.movieId,
                    title: e.title,
                    posterPath: e.posterPath,
                    subtitle: '${e.personalRating.toStringAsFixed(1)} ★',
                  )).toList(),
                  isDark: isDark,
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Text(
                  'QUICK ACCESS',
                  style: AppTextStyles.label(color: textSecondary),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _QuickNavCard(
                      label: 'Discover',
                      icon: Icons.explore_rounded,
                      color: AppColors.accentRed,
                      isDark: isDark,
                      onTap: () => Navigator.pushReplacementNamed(context, RouteNames.discovery),
                    ),
                    const SizedBox(width: 12),
                    _QuickNavCard(
                      label: 'Wishlist',
                      icon: Icons.favorite_rounded,
                      color: const Color(0xFFEC4899),
                      isDark: isDark,
                      onTap: () => Navigator.pushReplacementNamed(context, RouteNames.wishlist),
                    ),
                    const SizedBox(width: 12),
                    _QuickNavCard(
                      label: 'Diary',
                      icon: Icons.book_rounded,
                      color: const Color(0xFF3B82F6),
                      isDark: isDark,
                      onTap: () => Navigator.pushReplacementNamed(context, RouteNames.diary),
                    ),
                    const SizedBox(width: 12),
                    _QuickNavCard(
                      label: 'Edit Lab',
                      icon: Icons.brush_rounded,
                      color: AppColors.secondaryAccent,
                      isDark: isDark,
                      onTap: () => Navigator.pushReplacementNamed(context, RouteNames.editLab),
                    ),
                    const SizedBox(width: 12),
                    _QuickNavCard(
                      label: 'Statistics',
                      icon: Icons.bar_chart_rounded,
                      color: AppColors.success,
                      isDark: isDark,
                      onTap: () => Navigator.pushReplacementNamed(context, RouteNames.statistics),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Text(
                  'TRENDING NOW',
                  style: AppTextStyles.label(color: textSecondary),
                ),
              ),
            ),
            if (movieProvider.trending.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 160,
                    childAspectRatio: 0.55,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final m = movieProvider.trending[index];
                      return MovieCard(
                        title: m.title,
                        posterPath: m.posterPath,
                        rating: m.voteAverage,
                        isDark: isDark,
                        heroTag: 'home_trending_${m.id}',
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            RouteNames.movieDetails,
                            arguments: {'movieId': m.id},
                          );
                        },
                      );
                    },
                    childCount: (movieProvider.trending.length > 12
                            ? 12
                            : movieProvider.trending.length),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isDark;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;

    // Not wrapped in Expanded here: callers add `.animate()`, which would put the
    // Expanded inside an animation widget instead of directly in the Row.
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.hairline : AppColors.lightHairline,
            width: 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: AppColors.accentRed),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTextStyles.mono(color: textColor, fontSize: 16),
            ),
            const SizedBox(height: 2),
            Text(
              label.toUpperCase(),
              style: AppTextStyles.label(
                color: isDark ? AppColors.textSecondary : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
    );
  }
}

class _QuickNavCard extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickNavCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_QuickNavCard> createState() => _QuickNavCardState();
}

class _QuickNavCardState extends State<_QuickNavCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _hovered ? 1.06 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 100,
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hovered
                    ? widget.color.withValues(alpha: 0.5)
                    : (isDark ? AppColors.hairline : AppColors.lightHairline),
                width: 0.5,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.25),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  padding: EdgeInsets.all(_hovered ? 8 : 6),
                  decoration: BoxDecoration(
                    color: _hovered
                        ? widget.color.withValues(alpha: 0.18)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(widget.icon, color: widget.color, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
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
