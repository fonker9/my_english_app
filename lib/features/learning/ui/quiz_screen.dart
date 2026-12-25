import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/features/learning/cubit/quiz_cubit.dart';
import 'package:my_english_app/features/learning/cubit/quiz_state.dart';
import 'package:my_english_app/features/learning/ui/session_result_screen.dart';
import 'package:my_english_app/features/learning/ui/session_widgets.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

/// Экран квиза (4 варианта ответа, смешанное направление en ↔ ru).
class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, this.mistakes});

  final List<Word>? mistakes;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<QuizCubit>(
      create: (_) => sl<QuizCubit>()..startQuiz(mistakes: mistakes),
      child: _QuizView(isPractice: mistakes != null),
    );
  }
}

class _QuizView extends StatefulWidget {
  const _QuizView({required this.isPractice});

  final bool isPractice;

  @override
  State<_QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<_QuizView> {
  Timer? _autoAdvanceTimer;

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    super.dispose();
  }

  void _onOptionTap(QuizCubit cubit, int optionIndex) {
    final state = cubit.state;
    if (state is! QuizLoaded || state.isAnswered) return;

    cubit.selectAnswer(optionIndex);
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = Timer(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      cubit.nextQuestion();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<QuizCubit, QuizState>(
          listener: (context, state) {
            if (state is QuizFinished) {
              context.pushReplacement(
                '/learning/result',
                extra: SessionResult(
                  correctCount: state.correctCount,
                  wrongCount: state.wrongCount,
                  wrongWords: state.wrongWords,
                  retryRoute: '/learning/quiz',
                  isPractice: widget.isPractice,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is QuizLoading || state is QuizFinished) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }

            if (state is QuizError) {
              return SessionMessage(title: state.message);
            }

            if (state is QuizEmpty) {
              return const SessionMessage(
                title: 'Нет слов для повторения',
                subtitle:
                    'Сначала отметьте новые слова кнопкой «Учу» в карточках или возвращайтесь по расписанию повторений.',
              );
            }

            if (state is QuizLoaded) {
              final question = state.currentQuestion;
              final enToRu = question.direction == QuizDirection.enToRu;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 16.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SessionHeader(
                      label: widget.isPractice ? 'Повтор ошибок' : 'Вопрос',
                      current: state.currentIndex + 1,
                      total: state.questions.length,
                    ),
                    const SizedBox(height: 24),

                    StudyWordCard(
                      title: enToRu
                          ? 'Выберите перевод на русский'
                          : 'Выберите перевод на английский',
                      prompt: question.prompt,
                      transcription: enToRu ? question.word.transcription : '',
                    ),
                    const SizedBox(height: 24),

                    // 4 варианта ответа
                    Expanded(
                      child: ListView.separated(
                        itemCount: question.options.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final optionText = question.options[index];
                          final bgColor = _optionColor(state, index);
                          final textStyle = _optionTextStyle(state, index);

                          return GestureDetector(
                            onTap: () => _onOptionTap(
                              context.read<QuizCubit>(),
                              index,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Center(
                                child: Text(
                                  optionText,
                                  textAlign: TextAlign.center,
                                  style: textStyle,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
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

  Color _optionColor(QuizLoaded state, int index) {
    if (!state.isAnswered) {
      return AppColors.surface;
    }

    final correctIndex = state.currentQuestion.correctIndex;
    if (index == correctIndex) {
      return AppColors.success;
    }
    if (index == state.selectedOptionIndex) {
      return AppColors.error;
    }
    return AppColors.surface.withValues(alpha: 0.6);
  }

  TextStyle _optionTextStyle(QuizLoaded state, int index) {
    if (!state.isAnswered) {
      return AppTextStyles.quizOption;
    }

    final correctIndex = state.currentQuestion.correctIndex;
    if (index == correctIndex || index == state.selectedOptionIndex) {
      return AppTextStyles.quizOptionSelected;
    }
    return AppTextStyles.quizOption;
  }
}
