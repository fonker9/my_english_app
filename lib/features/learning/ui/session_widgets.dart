import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';

/// Номер текущего задания и прогресс в квизе и режиме написания.
class SessionHeader extends StatelessWidget {
  const SessionHeader({
    super.key,
    required this.label,
    required this.current,
    required this.total,
  });

  final String label;
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: AppColors.primary),
              onPressed: () => context.pop(),
            ),
            Expanded(
              child: Text(
                '$label $current из $total',
                textAlign: TextAlign.center,
                style: AppTextStyles.sectionTitle,
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 12),
        ProgressBar(current: current, total: total),
      ],
    );
  }
}

/// Сообщение при ошибке или отсутствии слов для занятия.
class SessionMessage extends StatelessWidget {
  const SessionMessage({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionHeader,
            ),
            if (subtitle case final text?) ...[
              const SizedBox(height: 12),
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppTextStyles.wordTranslation,
              ),
            ],
            const SizedBox(height: 24),
            AppButton(
              label: 'Назад',
              onPressed: () => context.pop(),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            ),
          ],
        ),
      ),
    );
  }
}
