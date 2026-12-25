import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_state.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_state.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';

/// Экран выбора режима обучения (Карточки, Квиз, Написание).
class LearningHubScreen extends StatelessWidget {
  const LearningHubScreen({super.key});

  Future<void> _openMode(BuildContext context, String route) async {
    await context.push(route);
    if (!context.mounted) return;
    context.read<DictionaryCubit>().refreshWords();
    context.read<ProfileCubit>().loadProfile();
    context.read<SwipeCubit>().refreshWords();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProfileCubit>().state;
    final profile = state is ProfileLoaded ? state : null;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: AppColors.primary,
                    ),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 8),
                  const Text('Обучение', style: AppTextStyles.sectionHeader),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Выберите режим тренировки',
                style: AppTextStyles.screenSubtitle,
              ),
              const SizedBox(height: 20),

              Expanded(
                child: BlocBuilder<DictionaryCubit, DictionaryState>(
                  builder: (context, state) {
                    final unseenCount = state is DictionaryLoaded
                        ? state.unseenWordsCount
                        : null;
                    // У квиза и написания общая очередь, как на главной.
                    final dueCount = state is DictionaryLoaded
                        ? state.dueForReviewCount
                        : profile?.dueReviewsCount ?? 0;
                    final reviewed = profile?.stats.todayReviews ?? 0;
                    final reviewProgress = profile == null
                        ? null
                        : _ModeProgress(
                            current: reviewed,
                            goal: reviewed + dueCount,
                            completedLabel: 'Всё повторено!',
                          );

                    return ListView(
                      children: [
                        _LearningModeCard(
                          icon: Icons.style_rounded,
                          accentColor: AppColors.secondary,
                          title: 'Карточки',
                          progress: profile == null
                              ? null
                              : _ModeProgress(
                                  current: profile.stats.todayNewWords.clamp(
                                    0,
                                    profile.dailyGoal,
                                  ),
                                  goal: profile.dailyGoal,
                                  completedLabel: 'Цель выполнена!',
                                  unseenCount: unseenCount,
                                ),
                          onTap: () => _openMode(context, '/learning/swipe'),
                        ),
                        const SizedBox(height: 16),
                        _LearningModeCard(
                          icon: Icons.quiz_rounded,
                          accentColor: AppColors.primary,
                          title: 'Квиз',
                          progress: reviewProgress,
                          onTap: () => _openMode(context, '/learning/quiz'),
                        ),
                        const SizedBox(height: 16),
                        _LearningModeCard(
                          icon: Icons.edit_note_rounded,
                          accentColor: AppColors.levelB2,
                          title: 'Написание',
                          progress: reviewProgress,
                          onTap: () => _openMode(context, '/learning/writing'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Дневной прогресс карточек или общей очереди повторений.
class _ModeProgress extends StatelessWidget {
  const _ModeProgress({
    required this.current,
    required this.goal,
    required this.completedLabel,
    this.unseenCount,
  });

  final int current;
  final int goal;
  final String completedLabel;
  final int? unseenCount;

  @override
  Widget build(BuildContext context) {
    final remaining = goal - current;
    final completed = goal > 0 && remaining == 0;
    final label = switch (unseenCount) {
      _ when goal == 0 => 'Нет повторений',
      _ when completed => completedLabel,
      0 => 'Нет новых слов',
      final int count when count < remaining =>
        'Доступно ${RussianPlurals.wordsWithCount(count)}',
      _ => 'Осталось ${RussianPlurals.wordsWithCount(remaining)}',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (completed) ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(label, style: AppTextStyles.dailyRemaining),
                ),
              ],
            ),
            if (goal > 0)
              Text('$current из $goal', style: AppTextStyles.swipeResultLabel),
          ],
        ),
        const SizedBox(height: 9),
        ProgressBar(
          current: current,
          total: goal,
          backgroundColor: AppColors.background,
          animate: true,
        ),
      ],
    );
  }
}

class _LearningModeCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final Widget? progress;
  final VoidCallback onTap;

  const _LearningModeCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: AppColors.background, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(title, style: AppTextStyles.daysOneTitle)),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ],
            ),
            ?progress,
          ],
        ),
      ),
    );
  }
}
