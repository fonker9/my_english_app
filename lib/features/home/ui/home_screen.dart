import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_state.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/features/learning/ui/review_mode.dart';
import 'package:my_english_app/features/profile/cubit/profile_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_state.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';

/// Главный экран-дашборд приложения.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openLearningHub(BuildContext context) async {
    await context.push('/learning');
    if (!context.mounted) return;
    context.read<ProfileCubit>().loadProfile();
    context.read<DictionaryCubit>().refreshWords();
    context.read<SwipeCubit>().refreshWords();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, profileState) {
            if (profileState is ProfileLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }

            if (profileState is ProfileError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    profileState.message,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.statusMessage,
                  ),
                ),
              );
            }

            if (profileState is ProfileLoaded) {
              return BlocBuilder<DictionaryCubit, DictionaryState>(
                builder: (context, dictState) {
                  final stats = profileState.stats;
                  final dueCount = dictState is DictionaryLoaded
                      ? dictState.dueForReviewCount
                      : profileState.dueReviewsCount;
                  final dailyGoal = profileState.dailyGoal;
                  final totalReviewsTarget = stats.todayReviews + dueCount;
                  final isNew =
                      !profileState.hasStartedLearning && dueCount == 0;
                  final reviewMessage = switch (dueCount) {
                    > 0 =>
                      'Осталось ${RussianPlurals.wordsWithCount(dueCount)}',
                    _ when stats.todayReviews > 0 =>
                      'На сегодня все повторения выполнены',
                    _ when isNew =>
                      'Чтобы добавить слово для повторения, нажмите «Учу» в карточках.',
                    _ => 'Сегодня нет слов для повторения',
                  };

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 24.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          'Здравствуйте, ${profileState.nickname}',
                          style: AppTextStyles.homeGreeting,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isNew
                              ? 'Готовы изучить первые слова?'
                              : 'Готовы продолжить изучение английского?',
                          style: AppTextStyles.screenSubtitle,
                        ),
                        const SizedBox(height: 24),

                        // Карточка серии дней (streak)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.local_fire_department_rounded,
                                  color: AppColors.levelC1,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${RussianPlurals.daysWithCount(stats.currentStreak)} подряд',
                                      style: AppTextStyles.daysOneTitle,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Рекорд: ${RussianPlurals.daysWithCount(stats.longestStreak)}',
                                      style: AppTextStyles.cardMeta,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Карточка ежедневной цели
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Ежедневная цель',
                                style: AppTextStyles.sectionTitle,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Новых слов',
                                    style: AppTextStyles.profileStatLabel,
                                  ),
                                  Text(
                                    '${stats.todayNewWords} / $dailyGoal',
                                    style: AppTextStyles.dailyCounter,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ProgressBar(
                                current: stats.todayNewWords,
                                total: dailyGoal,
                                height: 10,
                                backgroundColor: AppColors.background,
                              ),
                              if (totalReviewsTarget > 0) ...[
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Повторений',
                                      style: AppTextStyles.profileStatLabel,
                                    ),
                                    Text(
                                      '${stats.todayReviews} / $totalReviewsTarget',
                                      style: AppTextStyles.dailyCounter,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ProgressBar(
                                  current: stats.todayReviews,
                                  total: totalReviewsTarget,
                                  height: 10,
                                  color: AppColors.primary,
                                  backgroundColor: AppColors.background,
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Режимы работают с одной очередью слов.
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.cardDefault,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Повторение',
                                style: AppTextStyles.sectionTitle,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 20,
                                runSpacing: 8,
                                children: [
                                  for (final mode in ReviewMode.values)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          mode.icon,
                                          color: mode.color,
                                          size: 21,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            mode.title,
                                            style:
                                                AppTextStyles.profileStatLabel,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                reviewMessage,
                                style: AppTextStyles.wordTranslation,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Кнопка «Начать обучение»
                        AppButton(
                          label: 'Начать обучение',
                          onPressed: () => _openLearningHub(context),
                          textStyle: AppTextStyles.buttonLarge,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          radius: 16,
                        ),
                      ],
                    ),
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
