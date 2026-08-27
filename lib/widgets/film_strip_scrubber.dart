import 'package:flutter/material.dart';

import '../core/theme/colors.dart';
import '../core/theme/text_styles.dart';
import '../data/models/timestamp.dart';

class FilmStripScrubber extends StatefulWidget {
  final List<EditTimestamp> timestamps;
  final ValueChanged<EditTimestamp>? onTimestampSelected;
  final bool isDark;

  const FilmStripScrubber({
    super.key,
    required this.timestamps,
    this.onTimestampSelected,
    required this.isDark,
  });

  @override
  State<FilmStripScrubber> createState() => _FilmStripScrubberState();
}

class _FilmStripScrubberState extends State<FilmStripScrubber> {
  double _playheadPosition = 0;

  Color _labelColor(TimestampLabel label) => switch (label) {
    TimestampLabel.intro => AppColors.introColor,
    TimestampLabel.beatDrop => AppColors.beatDropColor,
    TimestampLabel.transition => AppColors.transitionColor,
    TimestampLabel.emotional => AppColors.emotionalColor,
    TimestampLabel.ending => AppColors.endingColor,
  };

  @override
  Widget build(BuildContext context) {
    final surfaceColor = widget.isDark ? AppColors.surface : AppColors.lightSurface;

    if (widget.timestamps.isEmpty) {
      return Center(
        child: Text(
          'No timestamps',
          style: AppTextStyles.bodyMedium(
            color: widget.isDark ? AppColors.textSecondary : AppColors.lightTextSecondary,
          ),
        ),
      );
    }

    final maxTime = widget.timestamps
        .map((t) => t.timeInSeconds)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() {
              _playheadPosition =
                  (details.localPosition.dx / constraints.maxWidth)
                      .clamp(0.0, 1.0);
            });
          },
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: CustomPaint(
              size: Size.infinite,
              painter: _FilmStripPainter(
                timestamps: widget.timestamps,
                maxTime: maxTime,
                playheadPosition: _playheadPosition,
                labelColor: _labelColor,
                isDark: widget.isDark,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilmStripPainter extends CustomPainter {
  final List<EditTimestamp> timestamps;
  final double maxTime;
  final double playheadPosition;
  final Color Function(TimestampLabel) labelColor;
  final bool isDark;

  _FilmStripPainter({
    required this.timestamps,
    required this.maxTime,
    required this.playheadPosition,
    required this.labelColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark ? AppColors.surface : AppColors.lightSurface;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      bgPaint,
    );

    final trackPaint = Paint()
      ..color = isDark ? AppColors.hairline : AppColors.lightHairline
      ..strokeWidth = 2;

    final trackY = size.height * 0.7;
    canvas.drawLine(
      Offset(12, trackY),
      Offset(size.width - 12, trackY),
      trackPaint,
    );

    for (final ts in timestamps) {
      final x = 12 + (ts.timeInSeconds / maxTime) * (size.width - 24);
      final tickPaint = Paint()
        ..color = labelColor(ts.label)
        ..strokeWidth = 2;

      canvas.drawLine(
        Offset(x, trackY - 8),
        Offset(x, trackY + 8),
        tickPaint,
      );

      final dotPaint = Paint()..color = labelColor(ts.label);
      canvas.drawCircle(Offset(x, trackY), 4, dotPaint);
    }

    final playheadX =
        12 + playheadPosition * (size.width - 24);
    final playheadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(playheadX, 8),
      Offset(playheadX, size.height - 8),
      playheadPaint,
    );

    final trianglePath = Path()
      ..moveTo(playheadX - 6, 4)
      ..lineTo(playheadX + 6, 4)
      ..lineTo(playheadX, 10)
      ..close();

    canvas.drawPath(
      trianglePath,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _FilmStripPainter oldDelegate) =>
      oldDelegate.playheadPosition != playheadPosition;
}
