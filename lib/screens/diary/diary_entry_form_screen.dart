import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../data/models/diary_entry.dart';
import '../../providers/diary_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/rating_widget.dart';

class DiaryEntryFormScreen extends StatefulWidget {
  final int? prefillMovieId;
  final String? prefillTitle;
  final String? prefillPosterPath;
  final String? prefillBackdropPath;
  final List<String>? prefillGenres;
  final String? prefillReleaseDate;
  final bool editing;

  const DiaryEntryFormScreen({
    super.key,
    this.prefillMovieId,
    this.prefillTitle,
    this.prefillPosterPath,
    this.prefillBackdropPath,
    this.prefillGenres,
    this.prefillReleaseDate,
    this.editing = false,
  });

  @override
  State<DiaryEntryFormScreen> createState() => _DiaryEntryFormScreenState();
}

class _DiaryEntryFormScreenState extends State<DiaryEntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _dateWatched = DateTime.now();
  double _rating = 5.0;
  ViewingMethod _viewingMethod = ViewingMethod.home;

  @override
  void initState() {
    super.initState();
    if (widget.prefillTitle != null) {
      _titleController.text = widget.prefillTitle!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bgColor = isDark ? AppColors.background : AppColors.lightBackground;
    final textColor = isDark ? AppColors.textPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.editing ? 'Edit Entry' : 'New Diary Entry',
          style: AppTextStyles.headlineMedium(color: textColor),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('MOVIE TITLE', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleController,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: 'Enter movie title',
                hintStyle: TextStyle(color: textSecondary),
                filled: true,
                fillColor: surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.accentRed),
                ),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
            const SizedBox(height: 24),
            Text('DATE WATCHED', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _dateWatched,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _dateWatched = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, color: textSecondary, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      '${_dateWatched.day}/${_dateWatched.month}/${_dateWatched.year}',
                      style: TextStyle(color: textColor),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('RATING', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            RatingInput(
              value: _rating,
              onChanged: (v) => setState(() => _rating = v),
              isDark: isDark,
            ),
            const SizedBox(height: 24),
            Text('VIEWING METHOD', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ViewingMethodOption(
                    label: 'Theatre',
                    icon: Icons.movie_rounded,
                    isActive: _viewingMethod == ViewingMethod.theatre,
                    isDark: isDark,
                    onTap: () => setState(() => _viewingMethod = ViewingMethod.theatre),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ViewingMethodOption(
                    label: 'Home',
                    icon: Icons.home_rounded,
                    isActive: _viewingMethod == ViewingMethod.home,
                    isDark: isDark,
                    onTap: () => setState(() => _viewingMethod = ViewingMethod.home),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('REVIEW NOTES', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesController,
              style: TextStyle(color: textColor),
              maxLines: 5,
              maxLength: 1000,
              decoration: InputDecoration(
                hintText: 'What did you think?',
                hintStyle: TextStyle(color: textSecondary),
                filled: true,
                fillColor: surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.accentRed),
                ),
              ),
            ),
            const SizedBox(height: 24),
            CustomButton(
              label: 'Save Entry',
              icon: Icons.check_rounded,
              color: AppColors.accentRed,
              isDark: isDark,
              isFullWidth: true,
              onPressed: _save,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final entry = DiaryEntry(
      id: widget.editing ? widget.prefillMovieId.toString() : const Uuid().v4(),
      movieId: widget.prefillMovieId ?? DateTime.now().millisecondsSinceEpoch,
      title: _titleController.text.trim(),
      posterPath: widget.prefillPosterPath,
      backdropPath: widget.prefillBackdropPath,
      dateWatched: _dateWatched,
      personalRating: _rating,
      reviewNotes: _notesController.text.trim(),
      viewingMethod: _viewingMethod,
      releaseDate: widget.prefillReleaseDate,
      genres: widget.prefillGenres ?? [],
    );

    final provider = context.read<DiaryProvider>();
    if (widget.editing) {
      provider.updateEntry(entry);
    } else {
      provider.addEntry(entry);
    }

    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.editing ? 'Entry updated' : 'Entry saved')),
    );
    Navigator.pop(context);
  }
}

class _ViewingMethodOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const _ViewingMethodOption({
    required this.label,
    required this.icon,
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
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.accentRed.withValues(alpha: 0.15)
              : (isDark ? AppColors.surface : AppColors.lightSurface),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? AppColors.accentRed : (isDark ? AppColors.hairline : AppColors.lightHairline),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isActive ? AppColors.accentRed : AppColors.textSecondary, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppColors.accentRed : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
