import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';
import '../../data/models/timestamp.dart';
import '../../data/models/edit_template.dart';
import '../../providers/editlab_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/custom_button.dart';

class EditTemplateFormScreen extends StatefulWidget {
  const EditTemplateFormScreen({super.key});

  @override
  State<EditTemplateFormScreen> createState() => _EditTemplateFormScreenState();
}

class _EditTemplateFormScreenState extends State<EditTemplateFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final List<EditTimestamp> _selectedTimestamps = [];

  TimestampLabel _label = TimestampLabel.transition;
  int _timeInSeconds = 0;
  String _songName = '';

  @override
  void dispose() {
    _nameController.dispose();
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
          'New Template',
          style: AppTextStyles.headlineMedium(color: textColor),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('TEMPLATE NAME', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: 'Enter template name',
                hintStyle: TextStyle(color: textSecondary),
                filled: true,
                fillColor: surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.secondaryAccent),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Name is required';
                if (v.trim().length < 2) return 'Name must be at least 2 characters';
                return null;
              },
            ),
            const SizedBox(height: 24),
            Text('ADD TIMESTAMP', style: AppTextStyles.label(color: textSecondary)),
            const SizedBox(height: 8),
            _buildTimestampForm(surfaceColor, textColor, textSecondary, isDark),
            const SizedBox(height: 16),
            if (_selectedTimestamps.isNotEmpty) ...[
              Text(
                'ADDED TIMESTAMPS (${_selectedTimestamps.length})',
                style: AppTextStyles.label(color: textSecondary),
              ),
              const SizedBox(height: 8),
              ...List.generate(_selectedTimestamps.length, (i) {
                final ts = _selectedTimestamps[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      _LabelDot(ts.label),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(ts.timeInSeconds),
                        style: AppTextStyles.mono(color: textColor, fontSize: 12),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ts.songName.isEmpty ? 'No song' : ts.songName,
                          style: TextStyle(color: textSecondary, fontSize: 13),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        color: textSecondary,
                        onPressed: () {
                          setState(() => _selectedTimestamps.removeAt(i));
                        },
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 24),
            CustomButton(
              label: 'Save Template',
              icon: Icons.save_rounded,
              color: AppColors.secondaryAccent,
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

  Widget _buildTimestampForm(Color surfaceColor, Color textColor, Color textSecondary, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<TimestampLabel>(
            initialValue: _label,
            dropdownColor: surfaceColor,
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              labelText: 'Label',
              labelStyle: TextStyle(color: textSecondary),
              border: InputBorder.none,
            ),
            items: TimestampLabel.values.map((l) {
              return DropdownMenuItem(
                value: l,
                    child: Row(
                      children: [
                        _LabelDot(l),
                    const SizedBox(width: 8),
                    Text(l.name.capitalize),
                  ],
                ),
              );
            }).toList(),
            onChanged: (v) => setState(() => _label = v ?? _label),
          ),
          const SizedBox(height: 8),
          TextFormField(
            keyboardType: TextInputType.number,
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              labelText: 'Time (seconds)',
              labelStyle: TextStyle(color: textSecondary),
              border: InputBorder.none,
            ),
            onChanged: (v) => _timeInSeconds = int.tryParse(v) ?? 0,
          ),
          const SizedBox(height: 8),
          TextFormField(
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              labelText: 'Song name (optional)',
              labelStyle: TextStyle(color: textSecondary),
              border: InputBorder.none,
            ),
            onChanged: (v) => _songName = v,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _selectedTimestamps.add(EditTimestamp(
                    id: const Uuid().v4(),
                    movieId: 0,
                    label: _label,
                    timeInSeconds: _timeInSeconds,
                    songName: _songName,
                    isPersonal: true,
                  ));
                });
              },
              icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.secondaryAccent),
              label: const Text('Add', style: TextStyle(color: AppColors.secondaryAccent)),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTimestamps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one timestamp')),
      );
      return;
    }

    final template = EditTemplate(
      id: const Uuid().v4(),
      name: _nameController.text.trim(),
      movieId: 0,
      timestampIds: _selectedTimestamps.map((t) => t.id).toList(),
      createdAt: DateTime.now(),
    );

    context.read<EditLabProvider>().addTemplate(template);
    for (final ts in _selectedTimestamps) {
      context.read<EditLabProvider>().addTimestamp(ts);
    }

    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Template saved')),
    );
    Navigator.pop(context);
  }
}

class _LabelDot extends StatelessWidget {
  final TimestampLabel label;
  const _LabelDot(this.label);

  @override
  Widget build(BuildContext context) {
    final color = switch (label) {
      TimestampLabel.intro => AppColors.introColor,
      TimestampLabel.beatDrop => AppColors.beatDropColor,
      TimestampLabel.transition => AppColors.transitionColor,
      TimestampLabel.emotional => AppColors.emotionalColor,
      TimestampLabel.ending => AppColors.endingColor,
    };
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

extension StringCapitalize on String {
  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
