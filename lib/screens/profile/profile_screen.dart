import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_links.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../providers/profile_provider.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;
    final profile = context.watch<ProfileProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    final allGenres = [
      'Action', 'Comedy', 'Drama', 'Horror', 'Sci-Fi',
      'Thriller', 'Romance', 'Animation', 'Documentary', 'Fantasy'
    ];

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'PROFILE',
              style: AppTextStyles.headlineLarge(color: textColor),
            ).animate().fadeIn(duration: 300.ms),
            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.accentRed.withValues(alpha: 0.15),
                    child: Text(
                      profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                      style: AppTextStyles.displayMedium(color: AppColors.accentRed),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _editName(context, profile, isDark, textColor, textSecondary, surfaceColor),
                    child: Text(
                      profile.name,
                      style: AppTextStyles.headlineMedium(color: textColor),
                    ),
                  ),
                  Text(
                    'Tap to edit',
                    style: AppTextStyles.bodySmall(color: textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildSection('THEME', isDark, textColor, textSecondary, [
              Row(
                children: [
                  Icon(
                    themeProvider.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: themeProvider.isDark ? AppColors.secondaryAccent : AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      themeProvider.isDark ? 'Dark Mode' : 'Light Mode',
                      style: TextStyle(color: textColor),
                    ),
                  ),
                  Switch(
                    value: themeProvider.isDark,
                    onChanged: (_) => themeProvider.toggleTheme(),
                    activeThumbColor: AppColors.secondaryAccent,
                  ),
                ],
              ),
            ]),
            const SizedBox(height: 20),
            _buildSection('FAVORITE GENRES', isDark, textColor, textSecondary, [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: allGenres.map((genre) {
                  final isActive = profile.profile.favoriteGenres.contains(genre);
                  return GestureDetector(
                    onTap: () => profile.toggleFavoriteGenre(genre),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.accentRed.withValues(alpha: 0.15)
                            : surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isActive ? AppColors.accentRed : AppColors.hairline,
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        genre.toUpperCase(),
                        style: AppTextStyles.label(
                          color: isActive ? AppColors.accentRed : textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ]),
            const SizedBox(height: 20),
            _buildSection('APP INFO', isDark, textColor, textSecondary, [
              _buildInfoRow('Version', '1.0.0', textSecondary),
              _buildInfoRow('Built with', 'Flutter', textSecondary),
            ]),
            const SizedBox(height: 20),
            _buildSection('ABOUT', isDark, textColor, textSecondary, [
              _buildLinkTile(
                icon: Icons.feedback_outlined,
                label: 'Send feedback',
                url: AppLinks.feedbackForm,
                textColor: textColor,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _open(AppLinks.tmdb),
                child: Text(
                  AppLinks.tmdbNotice,
                  style: AppTextStyles.bodySmall(color: textSecondary),
                ),
              ),
            ]),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, bool isDark, Color textColor, Color textSecondary, List<Widget> children) {
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
          Text(title, style: AppTextStyles.label(color: textSecondary)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLinkTile({
    required IconData icon,
    required String label,
    required String url,
    required Color textColor,
  }) {
    return InkWell(
      onTap: () => _open(url),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.accentRed),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(color: textColor))),
            const Icon(Icons.open_in_new_rounded, size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  static Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _buildInfoRow(String label, String value, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  void _editName(BuildContext context, ProfileProvider profile, bool isDark, Color textColor, Color textSecondary, Color surfaceColor) {
    final controller = TextEditingController(text: profile.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceColor,
        title: Text('Edit Name', style: TextStyle(color: textColor)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            hintText: 'Enter your name',
            hintStyle: TextStyle(color: textSecondary),
            filled: true,
            fillColor: isDark ? AppColors.background : AppColors.lightBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: textSecondary)),
          ),
          TextButton(
            onPressed: () {
              profile.updateName(controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Save', style: TextStyle(color: AppColors.accentRed)),
          ),
        ],
      ),
    );
  }
}
