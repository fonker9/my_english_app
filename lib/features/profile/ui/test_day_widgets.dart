import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/srs/study_day.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_state.dart';
import 'package:my_english_app/features/profile/cubit/study_day_cubit.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';

String _date(StudyDay day) {
  final date = day.now();
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  return '$dd.$mm.${date.year}';
}

/// Полоса над навигатором не закрывает кнопки и не перехватывает нажатия.
class TestDayBanner extends StatelessWidget {
  const TestDayBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudyDayCubit, StudyDay>(
      builder: (context, day) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (day.isTesting)
            Material(
              color: AppColors.primary,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    'Тест • ${_date(day)} (+${RussianPlurals.daysWithCount(day.offset)})',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.levelBadge,
                  ),
                ),
              ),
            ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: day.isTesting,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Переключение дня не меняет системную дату и настройки уведомлений.
class TestDayCard extends StatelessWidget {
  const TestDayCard({super.key});

  void _changeDay(BuildContext context, {bool reset = false}) {
    final cubit = context.read<StudyDayCubit>();
    if (reset) {
      cubit.reset();
    } else {
      cubit.advance();
    }
    context.read<ProfileCubit>().loadProfile();
    context.read<DictionaryCubit>().refreshWords();
    context.read<SwipeCubit>().refreshWords();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StudyDayCubit, StudyDay>(
      builder: (context, day) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Тестирование', style: AppTextStyles.sectionTitle),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${day.isTesting ? 'Тестовая дата' : 'Сегодня'} · ${_date(day)}',
                    style: AppTextStyles.inputLabel,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) => state is ProfileLoaded
                  ? Text(
                      'Новые слова: ${state.stats.todayNewWords} из ${state.dailyGoal}'
                      '   ·   К повторению: ${state.dueReviewsCount}',
                      style: AppTextStyles.wordTranslation,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Следующий день',
              icon: Icons.event_repeat_rounded,
              color: AppColors.secondary,
              padding: const EdgeInsets.symmetric(vertical: 12),
              onPressed: () => _changeDay(context),
            ),
            if (day.isTesting) ...[
              const SizedBox(height: 10),
              AppButton(
                label: 'На главную',
                padding: const EdgeInsets.symmetric(vertical: 12),
                onPressed: () => context.go('/home'),
              ),
              TextButton(
                onPressed: () => _changeDay(context, reset: true),
                child: const Text(
                  'Вернуть реальную дату',
                  style: AppTextStyles.inputLabel,
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Тестовые занятия не меняют ваш прогресс. Они сбросятся при возврате к реальной дате, выходе из аккаунта или перезапуске.',
              style: AppTextStyles.wordTranslation,
            ),
          ],
        ),
      ),
    );
  }
}
