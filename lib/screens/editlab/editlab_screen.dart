import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../core/constants/route_names.dart';
import '../../providers/editlab_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/timestamp_card.dart';
import '../../widgets/edit_template_card.dart';

class EditLabScreen extends StatefulWidget {
  const EditLabScreen({super.key});

  @override
  State<EditLabScreen> createState() => _EditLabScreenState();
}

class _EditLabScreenState extends State<EditLabScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final editLabProvider = context.watch<EditLabProvider>();

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  ClipPath(
                    clipper: _EditLabClipper(),
                    child: Container(
                      width: 32,
                      height: 32,
                      color: AppColors.secondaryAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'EDIT LAB',
                    style: AppTextStyles.headlineLarge(color: textColor),
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms),
            ),
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: AppColors.secondaryAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: AppColors.secondaryAccent,
                unselectedLabelColor: textSecondary,
                labelStyle: AppTextStyles.label(),
                tabs: const [
                  Tab(text: 'TRENDING'),
                  Tab(text: 'MY TEMPLATES'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTrendingTab(editLabProvider, isDark, textColor, textSecondary),
                  _buildTemplatesTab(editLabProvider, isDark, textColor, textSecondary),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.secondaryAccent,
        onPressed: () {
          Navigator.pushNamed(context, RouteNames.editLabTemplate);
        },
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildTrendingTab(EditLabProvider provider, bool isDark, Color textColor, Color textSecondary) {
    final trending = provider.getTrending();

    if (trending.isEmpty) {
      return const EmptyState(
        icon: Icons.brush_rounded,
        title: 'No timestamps yet',
        subtitle: 'Open a movie in Edit Lab to add timestamps',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: trending.length,
      itemBuilder: (context, index) {
        final timestamp = trending[index];
        return TimestampCard(
          timestamp: timestamp,
          isDark: isDark,
          textColor: textColor,
        ).animate().fadeIn(
              delay: Duration(milliseconds: 40 * index),
              duration: 300.ms,
            );
      },
    );
  }

  Widget _buildTemplatesTab(EditLabProvider provider, bool isDark, Color textColor, Color textSecondary) {
    final templates = provider.templates;

    if (templates.isEmpty) {
      return const EmptyState(
        icon: Icons.format_list_numbered_rounded,
        title: 'No templates yet',
        subtitle: 'Create your first edit template',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: templates.length,
      itemBuilder: (context, index) {
        final template = templates[index];
        return EditTemplateCard(
          template: template,
          isDark: isDark,
          textColor: textColor,
          textSecondary: textSecondary,
        ).animate().fadeIn(
              delay: Duration(milliseconds: 40 * index),
              duration: 300.ms,
            );
      },
    );
  }
}

class _EditLabClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, size.height * 0.1);
    path.lineTo(size.width * 0.7, 0);
    path.lineTo(size.width, size.height * 0.3);
    path.lineTo(size.width * 0.8, size.height);
    path.lineTo(size.width * 0.2, size.height);
    path.lineTo(0, size.height * 0.7);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
