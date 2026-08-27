import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/colors.dart';

class CustomButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final bool isDark;
  final VoidCallback? onPressed;
  final bool isFullWidth;
  final bool isFilled;

  const CustomButton({
    super.key,
    required this.label,
    this.icon,
    required this.color,
    required this.isDark,
    this.onPressed,
    this.isFullWidth = false,
    this.isFilled = true,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = widget.isDark ? AppColors.surface : AppColors.lightSurface;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.lightImpact();
        widget.onPressed?.call();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.isFullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: widget.isFilled
                ? widget.color.withValues(alpha: _isPressed ? 0.8 : 1.0)
                : surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: widget.isFilled
                ? null
                : Border.all(
                    color: widget.color.withValues(alpha: 0.4),
                    width: 1,
                  ),
          ),
          child: Row(
            mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 18,
                  color: widget.isFilled ? Colors.white : widget.color,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: widget.isFilled ? Colors.white : widget.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
