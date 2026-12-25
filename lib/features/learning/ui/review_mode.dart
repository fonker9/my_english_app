import 'package:flutter/material.dart';
import 'package:my_english_app/app/theme/app_colors.dart';

/// Режимы общей очереди повторений на главной и в разделе «Обучение».
enum ReviewMode {
  quiz('Квиз', Icons.quiz_rounded, AppColors.primary, '/learning/quiz'),
  writing(
    'Написание',
    Icons.edit_note_rounded,
    AppColors.levelB2,
    '/learning/writing',
  );

  const ReviewMode(this.title, this.icon, this.color, this.route);

  final String title;
  final IconData icon;
  final Color color;
  final String route;
}
