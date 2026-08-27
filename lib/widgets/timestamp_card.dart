import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/theme/text_styles.dart';
import '../data/models/timestamp.dart';
import '../core/utils/formatters.dart';

class TimestampCard extends StatelessWidget {
  final EditTimestamp timestamp;
  final bool isDark;
  final Color textColor;

  const TimestampCard({
    super.key,
    required this.timestamp,
    required this.isDark,
    required this.textColor,
  });

  Color get _labelColor => switch (timestamp.label) {
    TimestampLabel.intro => AppColors.introColor,
    TimestampLabel.beatDrop => AppColors.beatDropColor,
    TimestampLabel.transition => AppColors.transitionColor,
    TimestampLabel.emotional => AppColors.emotionalColor,
    TimestampLabel.ending => AppColors.endingColor,
  };

  @override
  Widget build(BuildContext context) {
    final surfaceColor = isDark ? AppColors.surface : AppColors.lightSurface;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.hairline : AppColors.lightHairline,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(
              color: _labelColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _labelColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        timestamp.label.name.toUpperCase(),
                        style: AppTextStyles.label(color: _labelColor),
                      ),
                    ),
                    if (timestamp.isPersonal) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.person_rounded, size: 12, color: AppColors.textSecondary),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  Formatters.timestamp(timestamp.timeInSeconds),
                  style: AppTextStyles.mono(color: textColor, fontSize: 16),
                ),
                if (timestamp.songName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    timestamp.songName,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (timestamp.popularity > 0)
            Text(
              '🔥 ${timestamp.popularity}',
              style: AppTextStyles.bodySmall(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}
