import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/theme/text_styles.dart';
import '../data/models/edit_template.dart';
import '../core/utils/formatters.dart';

class EditTemplateCard extends StatelessWidget {
  final EditTemplate template;
  final bool isDark;
  final Color textColor;
  final Color textSecondary;

  const EditTemplateCard({
    super.key,
    required this.template,
    required this.isDark,
    required this.textColor,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.secondaryAccent.withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.brush_rounded, size: 16, color: AppColors.secondaryAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  template.name,
                  style: AppTextStyles.titleLarge(color: textColor),
                ),
              ),
              Text(
                '${template.timestampIds.length} timestamps',
                style: AppTextStyles.bodySmall(color: textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Created ${Formatters.dateOnly(template.createdAt)}',
            style: AppTextStyles.bodySmall(color: textSecondary),
          ),
        ],
      ),
    );
  }
}
