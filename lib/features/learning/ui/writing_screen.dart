import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/features/learning/cubit/writing_cubit.dart';
import 'package:my_english_app/features/learning/cubit/writing_state.dart';
import 'package:my_english_app/features/learning/ui/session_result_screen.dart';
import 'package:my_english_app/features/learning/ui/session_widgets.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

/// Экран режима «Написание» (пользователь вводит английское слово по русскому переводу).
class WritingScreen extends StatelessWidget {
  const WritingScreen({super.key, this.mistakes});

  final List<Word>? mistakes;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<WritingCubit>(
      create: (_) => sl<WritingCubit>()..startSession(mistakes: mistakes),
      child: _WritingView(isPractice: mistakes != null),
    );
  }
}

class _WritingView extends StatefulWidget {
  const _WritingView({required this.isPractice});

  final bool isPractice;

  @override
  State<_WritingView> createState() => _WritingViewState();
}

class _WritingViewState extends State<_WritingView> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _autoAdvanceTimer;

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scheduleAdvance(WritingCubit cubit, {required bool isCorrect}) {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = Timer(
      Duration(milliseconds: isCorrect ? 1000 : 2000),
      () {
        if (!mounted) return;
        cubit.nextWord();
      },
    );
  }

  void _submitAnswer(WritingCubit cubit) {
    final state = cubit.state;
    if (state is! WritingLoaded || state.isAnswered) return;
    if (_textController.text.trim().isEmpty) return;

    cubit.checkAnswer(_textController.text);
    final updatedState = cubit.state;
    if (updatedState is WritingLoaded && updatedState.isAnswered) {
      _scheduleAdvance(
        cubit,
        isCorrect: updatedState.answerStatus == WritingAnswerStatus.correct,
      );
    }
  }

  void _skipWord(WritingCubit cubit) {
    final state = cubit.state;
    if (state is! WritingLoaded || state.isAnswered) return;

    cubit.skipWord();
    _scheduleAdvance(cubit, isCorrect: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<WritingCubit, WritingState>(
          listener: (context, state) {
            if (state is WritingFinished) {
              context.pushReplacement(
                '/learning/result',
                extra: SessionResult(
                  correctCount: state.correctCount,
                  wrongCount: state.wrongCount,
                  wrongWords: state.wrongWords,
                  retryRoute: '/learning/writing',
                  isPractice: widget.isPractice,
                ),
              );
            } else if (state is WritingLoaded && !state.isAnswered) {
              _textController.clear();
              _focusNode.requestFocus();
            }
          },
          builder: (context, state) {
            if (state is WritingLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }

            if (state is WritingError) {
              return SessionMessage(title: state.message);
            }

            if (state is WritingEmpty) {
              return const SessionMessage(
                title: 'Нет слов для написания',
                subtitle:
                    'Сначала отметьте новые слова кнопкой «Учу» в карточках или дождитесь времени повторения по SRS.',
              );
            }

            if (state is WritingLoaded) {
              final word = state.currentWord;
              final borderSide = _borderSideForStatus(state.answerStatus);

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 16.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SessionHeader(
                      label: widget.isPractice ? 'Повтор ошибок' : 'Слово',
                      current: state.currentIndex + 1,
                      total: state.words.length,
                    ),
                    const SizedBox(height: 24),

                    StudyWordCard(
                      title: 'Напишите слово на английском',
                      prompt: word.ru,
                      transcription: word.transcription,
                      transcriptionGap: 10,
                    ),
                    const SizedBox(height: 24),

                    // Поле ввода английского слова
                    TextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      readOnly: state.isAnswered,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      enableSuggestions: false,
                      onSubmitted: (_) =>
                          _submitAnswer(context.read<WritingCubit>()),
                      style: AppTextStyles.quizOption,
                      decoration: InputDecoration(
                        hintText: 'Введите слово...',
                        hintStyle: AppTextStyles.inputHint,
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: borderSide,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: borderSide,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: borderSide,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                      ),
                    ),

                    if (state.answerStatus == WritingAnswerStatus.wrong) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Правильный ответ: ${word.en}',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.daysOneTitle,
                      ),
                    ],

                    const SizedBox(height: 24),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _textController,
                      builder: (context, textValue, _) {
                        final canSubmit = !state.isAnswered &&
                            textValue.text.trim().isNotEmpty;
                        return AppButton(
                          label: 'Проверить',
                          radius: 14,
                          onPressed: canSubmit
                              ? () => _submitAnswer(context.read<WritingCubit>())
                              : null,
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: state.isAnswered
                          ? null
                          : () => _skipWord(context.read<WritingCubit>()),
                      child: const Text(
                        'Не помню',
                        style: AppTextStyles.inputLabel,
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

  BorderSide _borderSideForStatus(WritingAnswerStatus status) {
    switch (status) {
      case WritingAnswerStatus.initial:
        return BorderSide.none;
      case WritingAnswerStatus.correct:
        return const BorderSide(color: AppColors.success, width: 2.5);
      case WritingAnswerStatus.wrong:
        return const BorderSide(color: AppColors.error, width: 2.5);
    }
  }
}
