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
    this.animate = false,
  });

  final int current;
  final int total;
  final double height;
  final Color color;
  final Color backgroundColor;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final value = total > 0 ? (current / total).clamp(0.0, 1.0) : 0.0;
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      return _bar(value);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: value),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (_, progress, _) => _bar(progress),
    );
  }

  Widget _bar(double value) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value,
        minHeight: height,
        backgroundColor: backgroundColor,
        color: color,
      ),
    );
  }
}
