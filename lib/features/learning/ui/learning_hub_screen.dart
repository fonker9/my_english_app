import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_state.dart';
import 'package:my_english_app/features/learning/card_session.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/features/learning/ui/review_mode.dart';
import 'package:my_english_app/features/profile/cubit/profile_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_state.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';

/// Экран выбора режима обучения (Карточки, Квиз, Написание).
class LearningHubScreen extends StatelessWidget {
  const LearningHubScreen({super.key});

  Future<void> _openMode(BuildContext context, String route) async {
    if (route == '/learning/swipe') {
      context.read<SwipeCubit>().refreshWords();
    }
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
              Expanded(
                child: BlocBuilder<DictionaryCubit, DictionaryState>(
                  builder: (context, state) {
                    final unseenCount = state is DictionaryLoaded
                        ? state.availableCardCount
                        : null;
                    // У квиза и написания общая очередь, как на главной.
                    final dueCount = state is DictionaryLoaded
                        ? state.dueForReviewCount
                        : profile?.dueReviewsCount ?? 0;
                    final reviewed = profile?.stats.todayReviews ?? 0;
                    return ListView(
                      children: [
                        const Text(
                          'Новые слова',
                          style: AppTextStyles.sectionTitle,
                        ),
                        const SizedBox(height: 12),
                        _ModeGroup(
                          modes: [
                            _ModeRow(
                              icon: Icons.style_rounded,
                              accentColor: AppColors.secondary,
                              title: 'Карточки',
                              onTap: () =>
                                  _openMode(context, '/learning/swipe'),
                            ),
                          ],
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
                                  hasChecks:
                                      unseenCount == 0 &&
                                      state is DictionaryLoaded &&
                                      state.cardPlan.autoChecks &&
                                      state.vocabulary.familiar > 0 &&
                                      profile.stats.todayChecks <
                                          CardSession.checksPerDay,
                                ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Повторение',
                          style: AppTextStyles.sectionTitle,
                        ),
                        const SizedBox(height: 12),
                        _ModeGroup(
                          modes: [
                            for (final mode in ReviewMode.values)
                              _ModeRow(
                                icon: mode.icon,
                                accentColor: mode.color,
                                title: mode.title,
                                onTap: () => _openMode(context, mode.route),
                              ),
                          ],
                          progress: profile == null
                              ? null
                              : _ModeProgress(
                                  current: reviewed,
                                  goal: reviewed + dueCount,
                                  completedLabel: 'Всё повторено!',
                                ),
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
    this.hasChecks = false,
  });

  final int current;
  final int goal;
  final String completedLabel;
  final int? unseenCount;
  final bool hasChecks;

  @override
  Widget build(BuildContext context) {
    if (goal == 0) {
      return const Text('Нет повторений', style: AppTextStyles.wordTranslation);
    }
    final remaining = goal - current;
    final completed = remaining == 0;
    final label = switch (unseenCount) {
      _ when completed => completedLabel,
      0 => hasChecks ? 'Проверка знакомых слов' : 'Нет новых слов',
      final int count when count < remaining =>
        'Доступно ${RussianPlurals.wordsWithCount(count)}',
      _ => 'Осталось ${RussianPlurals.wordsWithCount(remaining)}',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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

/// У всех режимов внутри блока один дневной прогресс.
class _ModeGroup extends StatelessWidget {
  const _ModeGroup({required this.modes, required this.progress});

  final List<_ModeRow> modes;
  final Widget? progress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (modes.length > 1 && progress != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: progress,
            ),
          for (final mode in modes) ...[
            if (mode != modes.first)
              const Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: AppColors.background,
              ),
            InkWell(
              onTap: mode.onTap,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    mode,
                    if (modes.length == 1 && progress != null) ...[
                      const SizedBox(height: 14),
                      progress!,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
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
    );
  }
}
