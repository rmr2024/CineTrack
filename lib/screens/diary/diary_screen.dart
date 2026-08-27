import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/diary_entry.dart';
import '../../providers/diary_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/rating_widget.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final diaryProvider = context.watch<DiaryProvider>();
    final entries = diaryProvider.filteredEntries;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'DIARY',
                style: AppTextStyles.headlineLarge(color: textColor),
              ).animate().fadeIn(duration: 300.ms),
            ),
            _buildFilters(context, diaryProvider, isDark, textColor, textSecondary),
            Expanded(
              child: entries.isEmpty
                  ? const EmptyState(
                      icon: Icons.book_rounded,
                      title: 'Your diary is empty',
                      subtitle: 'Watch movies and log them here',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return _DiaryEntryCard(
                          entry: entry,
                          isDark: isDark,
                          textColor: textColor,
                          textSecondary: textSecondary,
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              RouteNames.diaryEntry,
                              arguments: {
                                'movieId': entry.movieId,
                                'title': entry.title,
                                'posterPath': entry.posterPath,
                                'editing': true,
                                'entryId': entry.id,
                              },
                            );
                          },
                          onDelete: () => _confirmDelete(context, diaryProvider, entry),
                        ).animate().fadeIn(
                              delay: Duration(milliseconds: 40 * index),
                              duration: 300.ms,
                            );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accentRed,
        onPressed: () {
          Navigator.pushNamed(context, RouteNames.diaryEntry);
        },
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildFilters(BuildContext context, DiaryProvider provider, bool isDark, Color textColor, Color textSecondary) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _FilterChip(
            label: 'All',
            isActive: provider.filterMethod == null && provider.filterYear == null,
            isDark: isDark,
            onTap: () {
              provider.setFilterMethod(null);
              provider.setFilterYear(null);
            },
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Theatre',
            isActive: provider.filterMethod == ViewingMethod.theatre,
            isDark: isDark,
            onTap: () {
              provider.setFilterMethod(
                provider.filterMethod == ViewingMethod.theatre ? null : ViewingMethod.theatre,
              );
            },
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Home',
            isActive: provider.filterMethod == ViewingMethod.home,
            isDark: isDark,
            onTap: () {
              provider.setFilterMethod(
                provider.filterMethod == ViewingMethod.home ? null : ViewingMethod.home,
              );
            },
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'This Year',
            isActive: provider.filterYear == DateTime.now().year,
            isDark: isDark,
            onTap: () {
              provider.setFilterYear(
                provider.filterYear == DateTime.now().year ? null : DateTime.now().year,
              );
            },
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, DiaryProvider provider, DiaryEntry entry) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Remove "${entry.title}" from your diary?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteEntry(entry.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _DiaryEntryCard extends StatelessWidget {
  final DiaryEntry entry;
  final bool isDark;
  final Color textColor;
  final Color textSecondary;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _DiaryEntryCard({
    required this.entry,
    required this.isDark,
    required this.textColor,
    required this.textSecondary,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key('diary_${entry.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_rounded, color: AppColors.error, size: 24),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: GestureDetector(
        onTap: onTap,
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
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  ApiConstants.posterUrl(entry.posterPath, size: 'w185'),
                  width: 45,
                  height: 68,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 45,
                    height: 68,
                    color: isDark ? AppColors.background : AppColors.lightBackground,
                    child: const Icon(Icons.movie_rounded, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: AppTextStyles.titleLarge(color: textColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.dateOnly(entry.dateWatched),
                      style: AppTextStyles.bodySmall(color: textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          entry.viewingMethod == ViewingMethod.theatre
                              ? Icons.movie_rounded
                              : Icons.home_rounded,
                          size: 14,
                          color: textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          entry.viewingMethod == ViewingMethod.theatre ? 'Theatre' : 'Home',
                          style: AppTextStyles.bodySmall(color: textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              RatingDisplay(value: entry.personalRating, isDark: isDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.accentRed.withValues(alpha: 0.15)
              : (isDark ? AppColors.surface : AppColors.lightSurface),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? AppColors.accentRed
                : (isDark ? AppColors.hairline : AppColors.lightHairline),
            width: 0.5,
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppTextStyles.label(
            color: isActive ? AppColors.accentRed : (isDark ? AppColors.textSecondary : AppColors.lightTextSecondary),
          ),
        ),
      ),
    );
  }
}
