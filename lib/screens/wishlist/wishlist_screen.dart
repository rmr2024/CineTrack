import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/route_names.dart';
import '../../providers/wishlist_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/empty_state.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final wishlistProvider = context.watch<WishlistProvider>();
    final items = wishlistProvider.items;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Text(
                'WISHLIST',
                style: AppTextStyles.headlineLarge(color: textColor),
              ).animate().fadeIn(duration: 300.ms),
            ),
            Expanded(
              child: items.isEmpty
                  ? const EmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: 'Your wishlist is empty',
                      subtitle: 'Browse movies and add them to your wishlist',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Dismissible(
                          key: Key('wishlist_${item.movieId}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.delete_rounded,
                                color: AppColors.error, size: 24),
                          ),
                          onDismissed: (_) {
                            wishlistProvider.removeFromWishlist(item.movieId);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${item.title} removed from wishlist'),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: AppColors.accentRed,
                                  onPressed: () {
                                    wishlistProvider.addToWishlist(item);
                                  },
                                ),
                              ),
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surface : AppColors.lightSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark ? AppColors.hairline : AppColors.lightHairline,
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(4),
                                    bottomRight: Radius.circular(8),
                                  ),
                                  child: Image.network(
                                    ApiConstants.posterUrl(item.posterPath, size: 'w185'),
                                    width: 50,
                                    height: 75,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 50,
                                      height: 75,
                                      color: isDark ? AppColors.background : AppColors.lightBackground,
                                      child: const Icon(Icons.movie_rounded, size: 20),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: AppTextStyles.titleLarge(color: textColor),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.star_rounded, color: AppColors.warning, size: 14),
                                          const SizedBox(width: 2),
                                          Text(
                                            item.voteAverage.toStringAsFixed(1),
                                            style: AppTextStyles.mono(color: AppColors.warning, fontSize: 12),
                                          ),
                                          if (item.releaseDate != null) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              item.releaseDate!,
                                              style: AppTextStyles.bodySmall(color: textSecondary),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.check_circle_outline_rounded,
                                          color: AppColors.success),
                                      onPressed: () {
                                        Navigator.pushNamed(
                                          context,
                                          RouteNames.diaryEntry,
                                          arguments: {
                                            'movieId': item.movieId,
                                            'title': item.title,
                                            'posterPath': item.posterPath,
                                            'backdropPath': item.backdropPath,
                                          },
                                        );
                                        wishlistProvider.removeFromWishlist(item.movieId);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Moved to Diary'),
                                          ),
                                        );
                                      },
                                      tooltip: 'Mark as Watched',
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.arrow_forward_ios_rounded,
                                          size: 16, color: textSecondary),
                                      onPressed: () {
                                        Navigator.pushNamed(
                                          context,
                                          RouteNames.movieDetails,
                                          arguments: {'movieId': item.movieId},
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: Duration(milliseconds: 40 * index), duration: 300.ms);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
