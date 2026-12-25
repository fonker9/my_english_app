import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/features/auth/cubit/auth_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_state.dart';
import 'package:my_english_app/features/profile/cubit/profile_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_state.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/vocabulary_bar.dart';

/// Экран профиля пользователя со статистикой и навигацией в настройки.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state is ProfileLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }

            if (state is ProfileError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.statusMessage,
                  ),
                ),
              );
            }

            if (state is ProfileLoaded) {
              final stats = state.stats;

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Text('Профиль', style: AppTextStyles.screenTitle),
                    ),
                    const SizedBox(height: 24),

                    // Аватар, никнейм и email
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: AppColors.background,
                              size: 36,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.nickname,
                                  style: AppTextStyles.sectionHeader,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (state.email.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    state.email,
                                    style: AppTextStyles.wordTranslation,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    const Text('Статистика', style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 12),

                    _StatTile(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: AppColors.levelC1,
                      label: 'Серия дней',
                      value:
                          '${stats.currentStreak} (макс: ${stats.longestStreak})',
                    ),
                    const SizedBox(height: 12),

                    _VocabularySummary(fallback: stats.totalWordsLearned),
                    const SizedBox(height: 12),

                    _StatTile(
                      icon: Icons.track_changes_rounded,
                      iconColor: AppColors.primary,
                      label: 'Точность квизов',
                      value: '${state.accuracyPercent}%',
                    ),

                    const SizedBox(height: 32),

                    AppButton(
                      label: 'Настройки',
                      icon: Icons.settings_rounded,
                      color: AppColors.secondary,
                      onPressed: () => context.push('/settings'),
                    ),

                    const SizedBox(height: 12),

                    AppButton(
                      label: 'Выйти',
                      icon: Icons.logout_rounded,
                      onPressed: () => context.read<AuthCubit>().signOut(),
                    ),
                  ],
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

class _VocabularySummary extends StatelessWidget {
  final int fallback;
  const _VocabularySummary({required this.fallback});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DictionaryCubit>().state;
    if (state is! DictionaryLoaded || state.vocabulary.familiar == 0) {
      return _StatTile(
        icon: Icons.menu_book_rounded,
        iconColor: AppColors.success,
        label: 'Изучено',
        value: RussianPlurals.wordsWithCount(
          state is DictionaryLoaded ? state.vocabulary.mastered : fallback,
        ),
      );
    }
    final counts = state.vocabulary;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Словарный запас', style: AppTextStyles.daysOneTitle),
          const SizedBox(height: 4),
          Text(
            'Оценка · ${RussianPlurals.wordsWithCount(counts.known)}',
            style: AppTextStyles.swipeReviewHint,
          ),
          const SizedBox(height: 14),
          VocabularyBar(
            counts: counts,
            familiarLabel: state.familiarLabel,
            height: 10,
          ),
          const SizedBox(height: 12),
          _line('Изучено', AppColors.success, counts.mastered),
          const SizedBox(height: 6),
          _line(state.familiarLabel, AppColors.familiar, counts.familiar),
        ],
      ),
    );
  }

  Widget _line(String label, Color color, int count) => Row(
    children: [
      Expanded(child: VocabularyLabel(label, color: color)),
      const SizedBox(width: 8),
      Text('$count', style: AppTextStyles.profileStatValue),
    ],
  );
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: AppTextStyles.profileStatLabel)),
          Text(value, style: AppTextStyles.profileStatValue),
        ],
      ),
    );
  }
}
