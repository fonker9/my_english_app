import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';
import 'package:my_english_app/data/repositories/settings_repository.dart';
import 'package:my_english_app/data/repositories/words_repository.dart';
import 'package:my_english_app/features/learning/card_session.dart';
import 'dictionary_state.dart';

/// Кубит управления словарём: загрузка слов, прогресса и фильтрация по уровням/темам.
class DictionaryCubit extends Cubit<DictionaryState> {
  static const List<String> cefrLevels = CardPlan.levels;

  final WordsRepository _wordsRepository;
  final ProgressRepository _progressRepository;
  final AuthRepository _authRepository;
  final SettingsRepository? _settings;

  StreamSubscription<String>? _cloudUpdatesSub;
  String? _pendingLevel;
  String? _pendingTopic;

  DictionaryCubit(
    this._wordsRepository,
    this._progressRepository, [
    AuthRepository? authRepository,
    this._settings,
  ]) : _authRepository = authRepository ?? sl<AuthRepository>(),
       super(const DictionaryLoading()) {
    _cloudUpdatesSub = _progressRepository.cloudUpdates.listen((updatedUid) {
      if (isClosed || updatedUid != _authRepository.currentUid) return;
      if (state is DictionaryLoaded) {
        final currentState = state as DictionaryLoaded;
        final updatedProgress = Map<int, WordProgress>.from(
          _progressRepository.getLocalProgress(updatedUid),
        );
        emit(currentState.copyWith(progressMap: updatedProgress));
      }
    });
  }

  /// Загружает слова из assets, список тем и прогресс текущего пользователя.
  Future<void> loadWords() async {
    try {
      emit(const DictionaryLoading());

      final uid = _authRepository.currentUid;
      if (uid == null) {
        emit(const DictionaryError('Пользователь не авторизован'));
        return;
      }

      final day = _progressRepository.studyDay;
      final words = await _wordsRepository.getAllWords();
      final topics = _wordsRepository.getAvailableTopics();
      final progressMap = await _progressRepository.loadAllProgress(uid);
      if (isClosed ||
          uid != _authRepository.currentUid ||
          !identical(day, _progressRepository.studyDay)) {
        return;
      }

      emit(
        DictionaryLoaded(
          cardPlan: _settings?.cardPlan(uid) ?? const CardPlan.beginner(),
          studyDay: day,
          allWords: words,
          progressMap: progressMap,
          availableTopics: topics,
          selectedLevel: _pendingLevel,
          selectedTopic: _pendingTopic,
        ),
      );
    } catch (e) {
      emit(DictionaryError('Ошибка загрузки словаря: $e'));
    }
  }

  /// Обновляет прогресс слов при возврате на экран словаря.
  Future<void> refreshWords() async {
    if (state is! DictionaryLoaded) {
      await loadWords();
      return;
    }

    final currentState = state as DictionaryLoaded;
    try {
      final uid = _authRepository.currentUid;
      if (uid == null) return;

      final day = _progressRepository.studyDay;
      final progressMap = await _progressRepository.loadAllProgress(uid);
      if (isClosed ||
          uid != _authRepository.currentUid ||
          !identical(day, _progressRepository.studyDay)) {
        return;
      }
      emit(
        currentState.copyWith(
          progressMap: progressMap,
          studyDay: day,
          cardPlan: _settings?.cardPlan(uid),
        ),
      );
    } catch (e) {
      emit(DictionaryError('Ошибка обновления словаря: $e'));
    }
  }

  /// Из словаря можно уточнить только ещё не подтверждённую оценку.
  bool resolveFamiliar(Word word, {required bool known}) {
    final uid = _authRepository.currentUid;
    final current = state;
    if (uid == null ||
        current is! DictionaryLoaded ||
        !current.isFamiliar(word) ||
        !identical(current.studyDay, _progressRepository.studyDay)) {
      return false;
    }
    final answer = CardSession.record(
      _progressRepository,
      uid,
      word.id,
      known: known,
      source: CardSource.dictionary,
    );
    if (answer == null) return false;
    emit(
      current.copyWith(
        progressMap: {...current.progressMap, word.id: answer.word},
      ),
    );
    return true;
  }

  Future<bool> setAutoChecks(bool enabled) async {
    final uid = _authRepository.currentUid;
    final current = state;
    final settings = _settings;
    if (uid == null || current is! DictionaryLoaded || settings == null) {
      return false;
    }
    final plan = current.cardPlan.withOptions(autoChecks: enabled);
    try {
      await settings.saveCardPlan(uid, plan);
      if (isClosed || uid != _authRepository.currentUid) return false;
      final latest = state;
      if (latest is DictionaryLoaded) {
        emit(latest.copyWith(cardPlan: settings.cardPlan(uid)));
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Переключает режим отображения словаря («По уровням» / «По темам»).
  void setFilterMode(DictionaryFilterMode mode) {
    if (state is DictionaryLoaded) {
      final currentState = state as DictionaryLoaded;
      emit(currentState.copyWith(filterMode: mode));
    }
  }

  /// Выбирает уровень (A1–C2) для просмотра слов (работает и до завершения загрузки).
  void selectLevel(String level) {
    _pendingLevel = level;
    _pendingTopic = null;

    if (state is DictionaryLoaded) {
      final currentState = state as DictionaryLoaded;
      emit(
        currentState.copyWith(
          selectedLevel: level,
          selectedTopic: null,
          searchQuery: '',
        ),
      );
    }
  }

  /// Выбирает тему для просмотра слов (работает и до завершения загрузки).
  void selectTopic(String topic) {
    _pendingLevel = null;
    _pendingTopic = topic;

    if (state is DictionaryLoaded) {
      final currentState = state as DictionaryLoaded;
      emit(
        currentState.copyWith(
          selectedLevel: null,
          selectedTopic: topic,
          searchQuery: '',
        ),
      );
    }
  }

  /// Определяет по строковому параметру маршрута, это уровень или тема, и применяет фильтр.
  void selectCategory(String category) {
    final normalized = category.trim().toLowerCase();
    if (cefrLevels.contains(normalized)) {
      selectLevel(normalized.toUpperCase());
    } else {
      selectTopic(category);
    }
  }

  /// Фильтрует слова в выбранном уровне/теме по строке поиска.
  void searchWords(String query) {
    if (state is DictionaryLoaded) {
      final currentState = state as DictionaryLoaded;
      emit(currentState.copyWith(searchQuery: query));
    }
  }

  /// Сбрасывает состояние кубита при выходе из аккаунта.
  void reset() {
    _pendingLevel = null;
    _pendingTopic = null;
    emit(const DictionaryLoading());
  }

  @override
  Future<void> close() async {
    await _cloudUpdatesSub?.cancel();
    return super.close();
  }
}
