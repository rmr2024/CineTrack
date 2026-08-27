import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/text_styles.dart';

/// The CineTrack brand mark: a distinctive "reel/clapper" hybrid formed
/// from a film strip with a notched play triangle cut into its face.
///
/// The mark is drawn entirely with a [CustomPainter] so it scales crisply
/// anywhere (splash, nav rail, about) and reads as a unique signature shape.
class CineTrackMark extends StatelessWidget {
  final double size;
  final Color? color;

  const CineTrackMark({super.key, this.size = 48, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CineTrackMarkPainter(color: color ?? AppColors.accentRed),
      ),
    );
  }
}

class _CineTrackMarkPainter extends CustomPainter {
  final Color color;

  _CineTrackMarkPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, h * 0.1, w, h * 0.8),
      Radius.circular(w * 0.12),
    );

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color, _lighten(color)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawRRect(bodyRect, bodyPaint);

    final holePaint = Paint()..blendMode = BlendMode.clear;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h * 0.28, w * 0.16, h * 0.2),
        Radius.circular(w * 0.04),
      ),
      holePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h * 0.58, w * 0.16, h * 0.2),
        Radius.circular(w * 0.04),
      ),
      holePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.84, h * 0.28, w * 0.16, h * 0.2),
        Radius.circular(w * 0.04),
      ),
      holePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.84, h * 0.58, w * 0.16, h * 0.2),
        Radius.circular(w * 0.04),
      ),
      holePaint,
    );

    final playPath = Path()
      ..moveTo(w * 0.44, h * 0.32)
      ..lineTo(w * 0.44, h * 0.68)
      ..lineTo(w * 0.72, h * 0.5)
      ..close();

    canvas.drawPath(playPath, Paint()..color = _lighten(color, 0.55));
  }

  Color _lighten(Color c, [double amount = 0.12]) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  bool shouldRepaint(covariant _CineTrackMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Lockup used in the splash screen and other identity moments.
class CineTrackLogo extends StatelessWidget {
  final double markSize;
  final double fontSize;
  final Color? textColor;

  const CineTrackLogo({
    super.key,
    this.markSize = 44,
    this.fontSize = 30,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CineTrackMark(size: markSize),
        const SizedBox(width: 12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Cine',
                style: AppTextStyles.displayMedium(
                  color: textColor ?? AppColors.textPrimary,
                ).copyWith(fontSize: fontSize, fontWeight: FontWeight.w800),
              ),
              TextSpan(
                text: 'Track',
                style: AppTextStyles.displayMedium(
                  color: AppColors.accentRed,
                ).copyWith(fontSize: fontSize, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
