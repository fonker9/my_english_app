import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/features/learning/cubit/review_schedule_cubit.dart';
import 'package:my_english_app/features/learning/ui/session_widgets.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

/// Итоговые данные завершённой учебной сессии для передачи на [SessionResultScreen].
class SessionResult extends Equatable {
  final int correctCount;
  final int wrongCount;
  final List<Word> wrongWords;
  final String retryRoute;
  final bool isPractice;

  const SessionResult({
    required this.correctCount,
    required this.wrongCount,
    required this.wrongWords,
    required this.retryRoute,
    this.isPractice = false,
  });

  /// Общее количество обработанных слов в сессии.
  int get totalCount => correctCount + wrongCount;

  /// Процент правильных ответов в сессии.
  int get accuracyPercent =>
      totalCount > 0 ? ((correctCount * 100) / totalCount).round() : 100;

  @override
  List<Object?> get props => [
    correctCount,
    wrongCount,
    wrongWords,
    retryRoute,
    isPractice,
  ];
}

/// Результаты квиза и режима написания.
class SessionResultScreen extends StatelessWidget {
  final SessionResult extra;

  const SessionResultScreen({super.key, required this.extra});

  @override
  Widget build(BuildContext context) {
    final accuracy = extra.accuracyPercent;
    final title = extra.isPractice
        ? (extra.wrongCount == 0 ? 'Ошибки исправлены!' : 'Работа над ошибками')
        : (accuracy >= 70 ? 'Отличная работа!' : 'Можно лучше!');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.screenTitle,
                    ),
                    const SizedBox(height: 24),

                    _ResultChart(result: extra),

                    if (extra.isPractice) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Статистика и расписание не изменились.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.wordTranslation,
                      ),
                    ],
                    const SizedBox(height: 24),
                    BlocProvider(
                      create: (_) => sl<ReviewScheduleCubit>(),
                      child: _ReviewActions(result: extra),
                    ),
                    if (extra.wrongWords.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      const Text(
                        'Слова с ошибками',
                        style: AppTextStyles.sectionTitle,
                      ),
                      const SizedBox(height: 12),
                      ...extra.wrongWords.map(
                        (word) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: WordCard.result(word: word),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SessionHomeButton(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultChart extends StatelessWidget {
  const _ResultChart({required this.result});

  final SessionResult result;

  @override
  Widget build(BuildContext context) {
    final ratio = result.totalCount > 0
        ? (result.correctCount / result.totalCount).clamp(0.0, 1.0)
        : 1.0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    backgroundColor: result.wrongCount > 0
                        ? AppColors.error
                        : AppColors.background,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.success,
                    ),
                  ),
                ),
                Text(
                  '${result.accuracyPercent}%',
                  style: AppTextStyles.authTitle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 8,
            children: [
              _ResultBadge(
                color: AppColors.success,
                label: 'Правильно',
                value: '${result.correctCount}',
              ),
              _ResultBadge(
                color: AppColors.error,
                label: 'Ошибок',
                value: '${result.wrongCount}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewActions extends StatelessWidget {
  const _ReviewActions({required this.result});

  final SessionResult result;

  @override
  Widget build(BuildContext context) {
    final mode = result.retryRoute == '/learning/quiz' ? 'квиз' : 'написание';
    return BlocBuilder<ReviewScheduleCubit, ReviewSchedule>(
      builder: (context, schedule) {
        final next = schedule.nextReview?.toLocal();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (schedule.remaining > 0)
              AppButton(
                label:
                    'Продолжить $mode (${RussianPlurals.wordsWithCount(schedule.remaining)})',
                color: AppColors.secondary,
                radius: 14,
                onPressed: () {
                  final cubit = context.read<ReviewScheduleCubit>()..refresh();
                  if (cubit.state.remaining > 0) {
                    context.pushReplacement(result.retryRoute);
                  }
                },
              )
            else ...[
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 32,
              ),
              const SizedBox(height: 8),
              const Text(
                'Все повторения выполнены!',
                textAlign: TextAlign.center,
                style: AppTextStyles.daysOneTitle,
              ),
              const SizedBox(height: 6),
              Text(
                next == null
                    ? 'Новые слова можно добавить в карточках.'
                    : 'Следующее повторение — ${_formatDate(next)}',
                textAlign: TextAlign.center,
                style: AppTextStyles.wordTranslation,
              ),
            ],
            if (result.wrongWords.isNotEmpty) ...[
              const SizedBox(height: 16),
              AppButton(
                label:
                    'Повторить ошибки (${RussianPlurals.wordsWithCount(result.wrongWords.length)})',
                color: AppColors.levelB2,
                radius: 14,
                onPressed: () => context.pushReplacement(
                  result.retryRoute,
                  extra: result.wrongWords,
                ),
              ),
              if (!result.isPractice) ...[
                const SizedBox(height: 8),
                const Text(
                  'Тренировка не влияет на статистику и расписание.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.wordTranslation,
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  static String _formatDate(DateTime date) {
    const months = [
      'января',
      'февраля',
      'марта',
      'апреля',
      'мая',
      'июня',
      'июля',
      'августа',
      'сентября',
      'октября',
      'ноября',
      'декабря',
    ];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} в $hour:$minute';
  }
}

class _ResultBadge extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _ResultBadge({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text('$label: $value', style: AppTextStyles.inputLabel),
      ],
    );
  }
}
