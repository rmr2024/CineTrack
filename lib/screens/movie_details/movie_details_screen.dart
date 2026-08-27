import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/route_names.dart';
import '../../providers/movie_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/genre_label.dart';

class MovieDetailsScreen extends StatefulWidget {
  final int movieId;

  const MovieDetailsScreen({super.key, required this.movieId});

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MovieProvider>().getMovieDetails(widget.movieId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final movieProvider = context.watch<MovieProvider>();
    final wishlistProvider = context.watch<WishlistProvider>();

    final movie = movieProvider.selectedMovie;
    final isLoading = movieProvider.detailState == ApiState.loading;
    final isInWishlist = movie != null && wishlistProvider.isInWishlist(movie.id);

    return Scaffold(
      backgroundColor: bgColor,
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accentRed))
          : movie == null
              ? Center(
                  child: Text(
                    'Movie not found',
                    style: TextStyle(color: textSecondary),
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    _buildSliverAppBar(context, movie, isDark, textColor),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Hero(
                                  tag: 'poster_${movie.id}',
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(4),
                                      bottomRight: Radius.circular(12),
                                    ),
                                    child: Image.network(
                                      ApiConstants.posterUrl(movie.posterPath, size: 'w342'),
                                      width: 120,
                                      height: 180,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        width: 120,
                                        height: 180,
                                        color: isDark ? AppColors.surface : AppColors.lightSurface,
                                        child: const Icon(Icons.movie_rounded, size: 40),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        movie.title,
                                        style: AppTextStyles.headlineLarge(color: textColor),
                                      ),
                                      if (movie.releaseDate != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          movie.releaseDate!,
                                          style: AppTextStyles.bodySmall(color: textSecondary),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(Icons.star_rounded, color: AppColors.warning, size: 18),
                                          const SizedBox(width: 4),
                                          Text(
                                            movie.voteAverage.toStringAsFixed(1),
                                            style: AppTextStyles.mono(color: AppColors.warning, fontSize: 14),
                                          ),
                                        ],
                                      ),
                                      if (movie.director != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          'Director: ${movie.director}',
                                          style: AppTextStyles.bodySmall(color: textSecondary),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (movie.genres.isNotEmpty)
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: movie.genres.map((g) => GenreLabel(name: g, isDark: isDark)).toList(),
                              ),
                            const SizedBox(height: 20),
                            if (movie.overview.isNotEmpty) ...[
                              Text(
                                'OVERVIEW',
                                style: AppTextStyles.label(color: textSecondary),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                movie.overview,
                                style: AppTextStyles.bodyLarge(color: textColor),
                              ),
                            ],
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: CustomButton(
                                    label: isInWishlist ? 'In Wishlist' : 'Add to Wishlist',
                                    icon: isInWishlist ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    color: isInWishlist ? AppColors.accentRed : AppColors.textSecondary,
                                    isFilled: isInWishlist,
                                    isDark: isDark,
                                    onPressed: () {
                                      wishlistProvider.toggleWishlist(
                                        movieId: movie.id,
                                        title: movie.title,
                                        posterPath: movie.posterPath,
                                        backdropPath: movie.backdropPath,
                                        voteAverage: movie.voteAverage,
                                        releaseDate: movie.releaseDate,
                                        genres: movie.genres,
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: CustomButton(
                                    label: 'Mark Watched',
                                    icon: Icons.check_rounded,
                                    color: AppColors.success,
                                    isDark: isDark,
                                    onPressed: () {
                                      Navigator.pushNamed(
                                        context,
                                        RouteNames.diaryEntry,
                                        arguments: {
                                          'movieId': movie.id,
                                          'title': movie.title,
                                          'posterPath': movie.posterPath,
                                          'backdropPath': movie.backdropPath,
                                          'genres': movie.genres,
                                          'releaseDate': movie.releaseDate,
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            CustomButton(
                              label: 'Open in Edit Lab',
                              icon: Icons.brush_rounded,
                              color: AppColors.secondaryAccent,
                              isDark: isDark,
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  RouteNames.editLabMovie,
                                  arguments: {'movieId': movie.id},
                                );
                              },
                              isFullWidth: true,
                            ),
                            const SizedBox(height: 24),
                            if (movie.cast.isNotEmpty) ...[
                              Text(
                                'CAST',
                                style: AppTextStyles.label(color: textSecondary),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 100,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: movie.cast.length,
                                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                                  itemBuilder: (context, index) {
                                    final cast = movie.cast[index];
                                    return SizedBox(
                                      width: 70,
                                      child: Column(
                                        children: [
                                          CircleAvatar(
                                            radius: 28,
                                            backgroundColor: isDark ? AppColors.surface : AppColors.lightSurface,
                                            backgroundImage: cast.profilePath != null
                                                ? NetworkImage(ApiConstants.profileUrl(cast.profilePath))
                                                : null,
                                            child: cast.profilePath == null
                                                ? Icon(Icons.person_rounded, color: textSecondary, size: 24)
                                                : null,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            cast.name,
                                            style: AppTextStyles.bodySmall(color: textColor),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, dynamic movie, bool isDark, Color textColor) {
    final backdropUrl = ApiConstants.backdropUrl(movie.backdropPath);

    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: isDark ? AppColors.background : AppColors.lightBackground,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.4),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (backdropUrl.isNotEmpty)
              Image.network(
                backdropUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: isDark ? AppColors.surface : AppColors.lightSurface,
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC0B0B0D)],
                  stops: [0.4, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
