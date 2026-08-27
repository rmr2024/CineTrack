import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/colors.dart';
import '../core/theme/text_styles.dart';

class RatingInput extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final bool isDark;
  final double maxRating;
  final bool readOnly;

  const RatingInput({
    super.key,
    required this.value,
    required this.onChanged,
    required this.isDark,
    this.maxRating = 10,
    this.readOnly = false,
  });

  @override
  State<RatingInput> createState() => _RatingInputState();
}

class _RatingInputState extends State<RatingInput> {
  late double _currentValue;
  @override
  void initState() {
    super.initState();
    _currentValue = widget.value;
  }

  @override
  void didUpdateWidget(RatingInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _currentValue = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = widget.isDark ? AppColors.surface : AppColors.lightSurface;

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onHorizontalDragStart: widget.readOnly
              ? null
              : (details) {
                },
          onHorizontalDragUpdate: widget.readOnly
              ? null
              : (details) {
                  final newValue = (details.localPosition.dx / constraints.maxWidth)
                      .clamp(0.0, widget.maxRating);
                  final rounded = (newValue * 2).roundToDouble() / 2;
                  if (rounded != _currentValue) {
                    HapticFeedback.selectionClick();
                    setState(() => _currentValue = rounded);
                    widget.onChanged(rounded);
                  }
                },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _currentValue.toStringAsFixed(1),
                  style: AppTextStyles.mono(
                    color: AppColors.accentRed,
                    fontSize: 28,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '/ ${widget.maxRating.toInt()}',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class RatingDisplay extends StatelessWidget {
  final double value;
  final bool isDark;

  const RatingDisplay({
    super.key,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accentRed.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        value.toStringAsFixed(1),
        style: AppTextStyles.mono(color: AppColors.accentRed, fontSize: 14),
      ),
    );
  }
}
