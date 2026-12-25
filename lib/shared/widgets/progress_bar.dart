import 'package:flutter/material.dart';
import 'package:my_english_app/app/theme/app_colors.dart';

/// Прогресс по счётчикам. При отсутствии цели полоса остаётся пустой.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.current,
    required this.total,
    this.height = 8,
    this.color = AppColors.secondary,
    this.backgroundColor = AppColors.surface,
  });

  final int current;
  final int total;
  final double height;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: total > 0 ? (current / total).clamp(0.0, 1.0) : 0.0,
        minHeight: height,
        backgroundColor: backgroundColor,
        color: color,
      ),
    );
  }
}
