import 'package:flutter/material.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';

/// Кнопка действия. Во время загрузки блокирует повторное нажатие.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.color = AppColors.primary,
    this.textStyle = AppTextStyles.buttonMedium,
    this.maxLines,
    this.padding = const EdgeInsets.symmetric(vertical: 16),
    this.radius = 12,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final Color color;
  final TextStyle textStyle;
  final int? maxLines;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final foreground = textStyle.color ?? AppColors.white;
    return ElevatedButton.icon(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: foreground,
        padding: padding,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      icon: icon != null && !isLoading ? Icon(icon) : null,
      label: isLoading
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                semanticsLabel: label,
                color: foreground,
                strokeWidth: 2,
              ),
            )
          : Text(label, style: textStyle, maxLines: maxLines),
    );
  }
}
