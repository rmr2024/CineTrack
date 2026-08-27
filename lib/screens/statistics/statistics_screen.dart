import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../providers/stats_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/statistics_card.dart';
import '../../widgets/poster_carousel.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final stats = context.watch<StatsProvider>();

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  'STATISTICS',
                  style: AppTextStyles.headlineLarge(color: textColor),
                ).animate().fadeIn(duration: 300.ms),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: StatisticsCard(
                            label: 'Total Watched',
                            value: '${stats.totalWatched}',
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatisticsCard(
                            label: 'Avg Rating',
                            value: stats.averageRating.toStringAsFixed(1),
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: StatisticsCard(
                            label: 'Theatre',
                            value: '${stats.theatreCount}',
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatisticsCard(
                            label: 'Home',
                            value: '${stats.homeCount}',
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1),
                  ],
                ),
              ),
            ),
            if (stats.totalWatched > 0) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(
                    'VIEWING SPLIT',
                    style: AppTextStyles.label(color: textSecondary),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 200,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildPieChart(stats, isDark, textColor),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Text(
                    'MOST-WATCHED GENRES',
                    style: AppTextStyles.label(color: textSecondary),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 200,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildBarChart(stats, isDark, textColor),
                  ),
                ),
              ),
            ],
            if (stats.highestRated.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Text(
                    'HIGHEST RATED',
                    style: AppTextStyles.label(color: textSecondary),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: PosterCarousel(
                  items: stats.highestRated.map((e) => CarouselItem(
                    id: e.movieId,
                    title: e.title,
                    posterPath: e.posterPath,
                    subtitle: '${e.personalRating.toStringAsFixed(1)} ★',
                  )).toList(),
                  isDark: isDark,
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(StatsProvider stats, bool isDark, Color textColor) {
    if (stats.theatreCount == 0 && stats.homeCount == 0) {
      return Center(
        child: Text('No data yet', style: TextStyle(color: textColor)),
      );
    }

    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        sections: [
          PieChartSectionData(
            value: stats.theatreCount.toDouble(),
            title: '${stats.theatreCount}',
            color: AppColors.accentRed,
            radius: 50,
            titleStyle: AppTextStyles.mono(color: Colors.white, fontSize: 12),
          ),
          PieChartSectionData(
            value: stats.homeCount.toDouble(),
            title: '${stats.homeCount}',
            color: AppColors.secondaryAccent,
            radius: 50,
            titleStyle: AppTextStyles.mono(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(StatsProvider stats, bool isDark, Color textColor) {
    final genreCounts = stats.genreCounts;
    if (genreCounts.isEmpty) {
      return Center(
        child: Text('No data yet', style: TextStyle(color: textColor)),
      );
    }

    final entries = genreCounts.entries.take(6).toList();
    final maxY = entries.isNotEmpty
        ? entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble()
        : 1.0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY + 1,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= entries.length) return const SizedBox();
                return Text(
                  entries[idx].key.length > 8
                      ? '${entries[idx].key.substring(0, 8)}…'
                      : entries[idx].key,
                  style: AppTextStyles.label(
                    color: isDark ? AppColors.textSecondary : AppColors.lightTextSecondary,
                  ),
                );
              },
            ),
          ),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: entries.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value.value.toDouble(),
                color: AppColors.accentRed,
                width: 24,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
