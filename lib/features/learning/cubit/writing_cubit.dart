import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/core/utils/levenshtein.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';
import 'package:my_english_app/data/repositories/words_repository.dart';
import 'package:my_english_app/features/learning/review_session.dart';
import 'writing_state.dart';

/// Кубит для режима «Написание» (ручной ввод английского слова с проверкой по Левенштейну).
class WritingCubit extends Cubit<WritingState> {
  static const int maxWordsPerSession = 10;

  final WordsRepository _wordsRepository;
  final ReviewSession _session;
  final AuthRepository _authRepository;
  final Random _random;

  WritingCubit(
    this._wordsRepository,
    ProgressRepository progressRepository, [
    AuthRepository? authRepository,
    Random? random,
  ])  : _session = ReviewSession(progressRepository),
        _authRepository = authRepository ?? sl<AuthRepository>(),
        _random = random ?? Random(),
        super(const WritingLoading());

  /// Загружает слова для повторения и формирует сессию написания (до 10 слов).
  Future<void> startSession({List<Word>? mistakes}) async {
    try {
      emit(const WritingLoading());

      final uid = _authRepository.currentUid;
      if (uid == null) {
        emit(const WritingError('Пользователь не авторизован'));
        return;
      }

      final allWords = await _wordsRepository.getAllWords();
      final sessionWords = await _session.start(
        uid: uid,
        allWords: allWords,
        limit: maxWordsPerSession,
        random: _random,
        mistakes: mistakes,
      );
      if (isClosed) return;
      if (sessionWords.isEmpty) {
        emit(const WritingEmpty());
        return;
      }

      emit(WritingLoaded(words: sessionWords));
    } catch (e) {
      if (isClosed) return;
      emit(WritingError('Ошибка запуска режима написания: $e'));
    }
  }

  /// Проверяет введённое слово [input] (допускается не более 1 опечатки для слов >= 3 символов).
  void checkAnswer(String input) {
    if (state is! WritingLoaded) return;
    final currentState = state as WritingLoaded;
    if (currentState.isAnswered || input.trim().isEmpty) return;

    final isCorrect = isAnswerAccepted(
      input,
      currentState.currentWord.en,
    );
    _processResult(
      currentState: currentState,
      isCorrect: isCorrect,
      submittedText: input,
    );
  }

  /// Фиксирует нажатие кнопки «Не помню» как неправильный ответ.
  void skipWord() {
    if (state is! WritingLoaded) return;
    final currentState = state as WritingLoaded;
    if (currentState.isAnswered) return;

    _processResult(
      currentState: currentState,
      isCorrect: false,
      submittedText: '',
    );
  }

  void _processResult({
    required WritingLoaded currentState,
    required bool isCorrect,
    required String submittedText,
  }) {
    final uid = _authRepository.currentUid;
    if (uid == null) return;

    final currentWord = currentState.currentWord;
    _session.recordAnswer(uid, currentWord, isCorrect);

    final updatedWrongWords = isCorrect
        ? currentState.wrongWords
        : [...currentState.wrongWords, currentWord];

    emit(
      currentState.copyWith(
        answerStatus: isCorrect
            ? WritingAnswerStatus.correct
            : WritingAnswerStatus.wrong,
        submittedText: submittedText,
        correctCount: currentState.correctCount + (isCorrect ? 1 : 0),
        wrongCount: currentState.wrongCount + (isCorrect ? 0 : 1),
        wrongWords: updatedWrongWords,
      ),
    );
  }

  /// Переходит к следующему слову или завершает сессию.
  void nextWord() {
    if (state is! WritingLoaded) return;
    final currentState = state as WritingLoaded;

    final nextIndex = currentState.currentIndex + 1;
    if (nextIndex >= currentState.words.length) {
      emit(
        WritingFinished(
          correctCount: currentState.correctCount,
          wrongCount: currentState.wrongCount,
          wrongWords: currentState.wrongWords,
        ),
      );
    } else {
      emit(
        currentState.copyWith(
          currentIndex: nextIndex,
          answerStatus: WritingAnswerStatus.initial,
          submittedText: '',
        ),
      );
    }
  }
}
