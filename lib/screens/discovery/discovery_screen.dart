import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../providers/movie_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/movie_card.dart';
import '../../widgets/empty_state.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MovieProvider>();
      provider.loadGenres();
      if (provider.trending.isEmpty) {
        provider.loadTrending();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<MovieProvider>().loadMoreSearch();
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<MovieProvider>().searchMovies(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;
    final movieProvider = context.watch<MovieProvider>();

    final displayedMovies = _searchController.text.isNotEmpty
        ? movieProvider.searchResults
        : movieProvider.trending;

    final state = _searchController.text.isNotEmpty
        ? movieProvider.searchState
        : movieProvider.trendingState;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  'DISCOVER',
                  style: AppTextStyles.headlineLarge(color: textColor),
                ).animate().fadeIn(duration: 300.ms),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? AppColors.hairline : AppColors.lightHairline,
                      width: 0.5,
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Search movies...',
                      hintStyle: TextStyle(color: textSecondary),
                      prefixIcon: Icon(Icons.search_rounded, color: textSecondary),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear_rounded, color: textSecondary),
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
              ),
            ),
            if (movieProvider.genres.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: movieProvider.genres.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final genre = movieProvider.genres[index];
                      final isSelected = movieProvider.selectedGenreIds
                          .contains(genre['id'] as int);
                      return GestureDetector(
                        onTap: () =>
                            movieProvider.toggleGenre(genre['id'] as int),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.accentRed.withValues(alpha: 0.15)
                                : surfaceColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.accentRed
                                  : (isDark
                                      ? AppColors.hairline
                                      : AppColors.lightHairline),
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            (genre['name'] as String).toUpperCase(),
                            style: AppTextStyles.label(
                              color: isSelected
                                  ? AppColors.accentRed
                                  : textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (state == ApiState.loading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accentRed),
                ),
              )
            else if (state == ApiState.error)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline_rounded,
                          size: 48, color: AppColors.error),
                      const SizedBox(height: 16),
                      Text(
                        movieProvider.errorMessage ?? 'Something went wrong',
                        style: TextStyle(color: textSecondary),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          if (_searchController.text.isNotEmpty) {
                            movieProvider.searchMovies(_searchController.text);
                          } else {
                            movieProvider.loadTrending();
                          }
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (state == ApiState.empty)
              const SliverFillRemaining(
                child: EmptyState(
                  icon: Icons.movie_creation_outlined,
                  title: 'No movies found',
                  subtitle: 'Try a different search or filter',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 160,
                    childAspectRatio: 0.55,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final movie = displayedMovies[index];
                      return MovieCard(
                        title: movie.title,
                        posterPath: movie.posterPath,
                        rating: movie.voteAverage,
                        isDark: isDark,
                        heroTag: 'discovery_${movie.id}',
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            RouteNames.movieDetails,
                            arguments: {'movieId': movie.id},
                          );
                        },
                      ).animate().fadeIn(
                            delay: Duration(milliseconds: 40 * (index % 20)),
                            duration: 300.ms,
                          ).slideY(begin: 0.05);
                    },
                    childCount: displayedMovies.length,
                  ),
                ),
              ),
            if (movieProvider.searchState == ApiState.success &&
                movieProvider.hasMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.accentRed, strokeWidth: 2),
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
