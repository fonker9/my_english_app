import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';

/// Облачко помещается в свободную часть карточки над словом.
class FlipHint extends StatelessWidget {
  const FlipHint({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        reverseDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: Tween(begin: 0.88, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: visible ? const _Bubble() : null,
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: 4,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: const ColoredBox(
                color: AppColors.primary,
                child: SizedBox.square(dimension: 20),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.touch_app_rounded,
                  color: AppColors.background,
                  size: 26,
                ),
                SizedBox(width: 10),
                Text(
                  'Нажмите на карточку,\nчтобы её перевернуть',
                  style: AppTextStyles.flipHint,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
