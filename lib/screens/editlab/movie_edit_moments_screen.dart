import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../providers/editlab_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/timestamp_card.dart';

class MovieEditMomentsScreen extends StatelessWidget {
  final int movieId;

  const MovieEditMomentsScreen({super.key, required this.movieId});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final provider = context.watch<EditLabProvider>();
    final timestamps = provider.getTimestampsForMovie(movieId);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Movie Timestamps',
          style: AppTextStyles.headlineMedium(color: textColor),
        ),
      ),
      body: timestamps.isEmpty
          ? const EmptyState(
              icon: Icons.access_time_rounded,
              title: 'No timestamps for this movie',
              subtitle: 'Add timestamps to track key moments',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: timestamps.length,
              itemBuilder: (context, index) {
                return TimestampCard(
                  timestamp: timestamps[index],
                  isDark: isDark,
                  textColor: textColor,
                );
              },
            ),
    );
  }
}
