import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import '../cubit/placement_cubit.dart';
import '../cubit/placement_state.dart';

/// Первый выбор после авторизации и повторная настройка из профиля.
class PlacementScreen extends StatelessWidget {
  const PlacementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PlacementCubit>(),
      child: BlocConsumer<PlacementCubit, PlacementState>(
        listener: (context, state) {
          if (state is PlacementSaved) {
            context.read<SwipeCubit>().refreshWords();
            context.read<DictionaryCubit>().refreshWords();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          } else if (state is PlacementFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message, style: AppTextStyles.snackbar),
                backgroundColor: AppColors.primary,
              ),
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<PlacementCubit>();
          final busy = state is PlacementBusy || state is PlacementSaved;
          final inTest = state is PlacementAsking || state is PlacementResult;
          return PopScope(
            canPop: !busy && !inTest,
            onPopInvokedWithResult: (popped, _) {
              if (!popped && inTest) cubit.restart();
            },
            child: Scaffold(
              backgroundColor: AppColors.background,
              body: SafeArea(
                child: busy
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : Column(
                        children: [
                          if (inTest || context.canPop())
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                              child: Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Назад',
                                    icon: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: inTest
                                        ? cubit.restart
                                        : () => context.pop(),
                                  ),
                                  Expanded(
                                    child: Text(
                                      state is PlacementAsking
                                          ? 'Вопрос ${state.number}'
                                          : 'Уровень карточек',
                                      style: AppTextStyles.daysOneTitle,
                                    ),
                                  ),
                                  if (state is PlacementAsking)
                                    _LevelBadge(
                                      level: state.question.word.level,
                                    ),
                                ],
                              ),
                            ),
                          Expanded(
                            child: CustomScrollView(
                              key: ValueKey(
                                state is PlacementAsking
                                    ? state.number
                                    : state.runtimeType,
                              ),
                              slivers: [
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 16,
                                    ),
                                    child: switch (state) {
                                      PlacementAsking() => _Question(state),
                                      PlacementResult() => _Result(state),
                                      _ => const _Welcome(),
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlacementCubit>();
    final saved = cubit.savedPlan;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SvgPicture.asset(
          'assets/launcher/book.svg',
          height: 146,
          excludeFromSemantics: true,
        ),
        Text(
          saved == null
              ? 'С чего начнём?'
              : 'Карточки от ${saved.level.toUpperCase()}',
          textAlign: TextAlign.center,
          style: AppTextStyles.screenTitle,
        ),
        const SizedBox(height: 10),
        Text(
          'Подберём сложность новых карточек. Уровень можно изменить в настройках.',
          textAlign: TextAlign.center,
          style: AppTextStyles.swipeReviewHint,
        ),
        const SizedBox(height: 30),
        _Choice(
          icon: Icons.auto_stories_rounded,
          color: AppColors.secondary,
          title: saved == null ? 'Я новичок' : 'Выбрать уровень',
          description: saved == null
              ? 'Начать с простых слов A1'
              : 'От A1 до C2 без теста',
          onTap: saved == null ? cubit.save : () => cubit.start(manual: true),
        ),
        const SizedBox(height: 14),
        _Choice(
          icon: Icons.quiz_rounded,
          color: AppColors.primary,
          title: 'Пройти тест',
          description: 'Проверить словарный запас и пропустить знакомые слова',
          onTap: () => cubit.start(),
        ),
        const SizedBox(height: 22),
        const Text(
          'В тесте от 4 до 35 вопросов. Если сомневаетесь, выбирайте «Не знаю».',
          textAlign: TextAlign.center,
          style: AppTextStyles.wordTranslation,
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final VoidCallback onTap;
  const _Choice({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(icon, size: 28, color: AppColors.background),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.daysOneTitle),
                    const SizedBox(height: 5),
                    Text(description, style: AppTextStyles.wordTranslation),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _Question extends StatelessWidget {
  final PlacementAsking state;
  const _Question(this.state);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlacementCubit>();
    final question = state.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final level in CardPlan.levels.take(
              CardPlan.levels.length - 1,
            ))
              Expanded(
                child: Container(
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: level == question.word.level
                        ? AppColors.levelColor(level)
                        : CardPlan.levels.indexOf(level) <
                              CardPlan.levels.indexOf(question.word.level)
                        ? AppColors.secondary
                        : AppColors.surface,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (state.inStage == 5) ...[
          const Text(
            'Ещё немного, чтобы уточнить уровень',
            style: AppTextStyles.wordTranslation,
          ),
          const SizedBox(height: 8),
        ],
        Text(
          question.sentence == null ? 'Выберите перевод' : 'Вставьте слово',
          style: AppTextStyles.sectionTitle,
        ),
        const SizedBox(height: 14),
        Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: 116),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.cardDefault,
            borderRadius: BorderRadius.circular(24),
          ),
          child: question.sentence == null
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    question.word.en,
                    style: AppTextStyles.placementWord,
                  ),
                )
              : Text(
                  question.sentence!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.placementSentence,
                ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < question.options.length; i++) ...[
          _Option(
            label: question.options[i],
            selected: state.choice == i,
            onTap: () => cubit.select(i),
          ),
          const SizedBox(height: 10),
        ],
        const Spacer(),
        TextButton(
          onPressed: () => cubit.next(unknown: true),
          child: const Text('Не знаю', style: AppTextStyles.inputLabel),
        ),
        const SizedBox(height: 6),
        AppButton(
          label: 'Дальше',
          onPressed: state.choice == null ? null : () => cubit.next(),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.secondary : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: selected
                  ? AppTextStyles.quizOptionSelected
                  : AppTextStyles.quizOption,
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level, this.large = false});
  final String level;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 28 : 14,
        vertical: large ? 15 : 7,
      ),
      decoration: BoxDecoration(
        color: AppColors.levelColor(level),
        borderRadius: BorderRadius.circular(large ? 24 : 12),
      ),
      child: Text(
        level.toUpperCase(),
        style: large
            ? AppTextStyles.placementLevel
            : AppTextStyles.placementBadge,
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.state);
  final PlacementResult state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlacementCubit>();
    final recommendation = state.recommended;
    final level = state.plan.level;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          recommendation == null ? 'Ваш выбор' : 'Рекомендация',
          textAlign: TextAlign.center,
          style: AppTextStyles.sectionHeader,
        ),
        const SizedBox(height: 16),
        Center(child: _LevelBadge(level: recommendation ?? level, large: true)),
        if (recommendation != null) ...[
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final (index, score) in state.scores.indexed)
                Text(
                  '${CardPlan.levels[index].toUpperCase()} · ${score.correct}/${score.total}',
                  style: AppTextStyles.profileStatLabel,
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Оценка по словарному запасу',
            textAlign: TextAlign.center,
            style: AppTextStyles.wordTranslation,
          ),
        ],
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Стартовый уровень',
                style: AppTextStyles.daysOneTitle,
              ),
              const SizedBox(height: 12),
              _LevelSelector(level),
              const SizedBox(height: 12),
              Text(
                state.skipped == 0
                    ? 'Все новые слова доступны в карточках.'
                    : 'Отметим ${RussianPlurals.wordsWithCount(state.skipped)} как знакомые. Проверить их можно в словаре во вкладке «Знаю».',
                style: AppTextStyles.swipeReviewHint,
              ),
              if (state.gaps > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Сначала разберём ${RussianPlurals.wordsWithCount(state.gaps)} из теста.',
                  style: AppTextStyles.wordTranslation,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Прогресс и расписание повторений сохранятся.',
          textAlign: TextAlign.center,
          style: AppTextStyles.wordTranslation,
        ),
        const SizedBox(height: 18),
        AppButton(
          label: 'Выбрать ${level.toUpperCase()}',
          onPressed: cubit.save,
        ),
      ],
    );
  }
}

class _LevelSelector extends StatelessWidget {
  const _LevelSelector(this.selected);
  final String selected;

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.sizeOf(context).width < 380 ? 3 : 6;
    return Column(
      children: [
        for (var start = 0; start < CardPlan.levels.length; start += columns)
          Row(
            children: [
              for (final code in CardPlan.levels.skip(start).take(columns))
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: code == selected,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Material(
                        color: code == selected
                            ? AppColors.primary
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () =>
                              context.read<PlacementCubit>().chooseLevel(code),
                          child: SizedBox(
                            height: 46,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  code.toUpperCase(),
                                  style: code == selected
                                      ? AppTextStyles.placementBadge
                                      : AppTextStyles.swipeResultLabel,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
