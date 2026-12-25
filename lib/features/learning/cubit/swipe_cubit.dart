import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/core/srs/srs_engine.dart';
import 'package:my_english_app/core/srs/study_day.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/features/learning/card_session.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';
import 'package:my_english_app/data/repositories/settings_repository.dart';
import 'package:my_english_app/data/repositories/words_repository.dart';
import 'swipe_state.dart';

/// Кубит для режима свайп-карточек (знакомство с новыми словами).
class SwipeCubit extends Cubit<SwipeState> {
  final WordsRepository _wordsRepository;
  final ProgressRepository _progressRepository;
  final SettingsRepository _settingsRepository;
  final AuthRepository _authRepository;

  StreamSubscription<String>? _cloudUpdatesSub;
  int _loadVersion = 0;
  int _sessionChecks = 0;
  int _sessionKnowCount = 0;
  int _sessionLearnCount = 0;
  StudyDay? _testHintDay;

  SwipeCubit(
    this._wordsRepository,
    this._progressRepository,
    this._settingsRepository, [
    AuthRepository? authRepository,
  ]) : _authRepository = authRepository ?? sl<AuthRepository>(),
       super(const SwipeLoading()) {
    _cloudUpdatesSub = _progressRepository.cloudUpdates.listen((updatedUid) {
      if (isClosed || updatedUid != _authRepository.currentUid) return;
      final hasStartedSession =
          _sessionKnowCount > 0 ||
          _sessionLearnCount > 0 ||
          (state is SwipeLoaded && (state as SwipeLoaded).currentIndex > 0);
      if (!hasStartedSession) {
        unawaited(_loadWordsInternal(triggerSync: false, showLoading: false));
      }
    });
  }

  /// Загружает слова со статусом `unseen`, дневную цель и статистику за сегодня.
  Future<void> loadWords() =>
      _loadWordsInternal(triggerSync: true, showLoading: true);

  Future<void> _loadWordsInternal({
    required bool triggerSync,
    required bool showLoading,
  }) async {
    final version = ++_loadVersion;
    try {
      if (showLoading) {
        emit(const SwipeLoading());
      }
      _sessionKnowCount = 0;
      _sessionLearnCount = 0;
      _sessionChecks = 0;

      final uid = _authRepository.currentUid;
      if (uid == null) {
        emit(const SwipeError('Пользователь не авторизован'));
        return;
      }

      final day = _progressRepository.studyDay;
      bool stale() =>
          isClosed ||
          version != _loadVersion ||
          uid != _authRepository.currentUid ||
          !identical(day, _progressRepository.studyDay);
      final allWords = await _wordsRepository.getAllWords();
      if (stale()) return;
      final progress = triggerSync
          ? await _progressRepository.loadAllProgress(uid)
          : _progressRepository.getLocalProgress(uid);
      var stats = triggerSync
          ? await _progressRepository.loadStats(uid)
          : _progressRepository.getLocalStats(uid);

      // Сбрасываем дневные счётчики, если последнее занятие было в другой день.
      if (stale()) return;
      final now = day.now();
      final resetStats = SrsEngine.resetDailyCountersIfNeeded(stats, now);
      if (resetStats != stats) {
        stats = resetStats;
        await _progressRepository.updateStats(uid, stats);
      }

      final settings = await _settingsRepository.loadSettings();
      if (stale()) return;
      final dailyGoal = settings.dailyNewWordsGoal;

      if (stats.todayNewWords >= dailyGoal) {
        emit(
          SwipeFinished(
            learnedCount: stats.todayNewWords,
            dailyGoal: dailyGoal,
          ),
        );
        return;
      }

      final plan =
          _settingsRepository.cardPlan(uid) ?? const CardPlan.beginner();
      final deck = CardSession.build(
        words: allWords,
        progress: progress,
        plan: plan,
        stats: stats,
        uid: uid,
        now: now,
        goal: dailyGoal,
      );

      if (deck.words.isEmpty) {
        emit(const SwipeEmpty());
        return;
      }

      final displayName = _authRepository.currentDisplayName;
      final nickname = (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : 'пользователь';

      emit(
        SwipeLoaded(
          words: deck.words,
          checkIds: deck.checkIds,
          currentIndex: 0,
          learnedCount: stats.todayNewWords,
          dailyGoal: dailyGoal,
          isFront: true,
          nickname: nickname,
        ),
      );
    } catch (e) {
      if (!isClosed && version == _loadVersion) {
        emit(SwipeError('Ошибка при загрузке слов: $e'));
      }
    }
  }

  void notKnowWord() => _answer(known: false);

  void knowWord() => _answer(known: true);

  void _answer({required bool known}) {
    final current = state;
    final uid = _authRepository.currentUid;
    if (current is! SwipeLoaded || uid == null) return;
    final word = current.words[current.currentIndex];
    final check = current.checkIds.contains(word.id);
    final answer = CardSession.record(
      _progressRepository,
      uid,
      word.id,
      known: known,
      source: check ? CardSource.automatic : CardSource.newWord,
    );
    // Слово могло измениться на другом устройстве за время занятия.
    if (answer == null) {
      unawaited(refreshWords());
      return;
    }
    if (known) {
      _sessionKnowCount++;
    } else {
      _sessionLearnCount++;
    }
    if (check) _sessionChecks++;
    final learned = answer.stats.todayNewWords;
    final nextIndex = current.currentIndex + 1;
    if (learned >= current.dailyGoal || nextIndex >= current.words.length) {
      emit(
        SwipeFinished(
          learnedCount: learned,
          dailyGoal: current.dailyGoal,
          sessionKnowCount: _sessionKnowCount,
          sessionLearnCount: _sessionLearnCount,
          sessionChecks: _sessionChecks,
        ),
      );
    } else {
      emit(
        current.copyWith(
          currentIndex: nextIndex,
          learnedCount: learned,
          isFront: true,
        ),
      );
    }
  }

  /// Вызывается только после открытия карточек, а не при фоновой загрузке.
  Future<bool> claimFlipHint() async {
    if (state is! SwipeLoaded) return false;
    final uid = _authRepository.currentUid;
    final created = _authRepository.currentUserCreatedAt?.toLocal();
    if (uid == null || created == null) return false;

    final day = _progressRepository.studyDay;
    final now = day.now();
    // Сравниваем календарные даты, в том числе при переводе часов.
    final dayIndex = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(created.year, created.month, created.day)).inDays;
    if (dayIndex < 0 || dayIndex > 1) return false;

    if (day.isTesting) {
      // При новом запуске теста создаётся другой экземпляр StudyDay.
      if (identical(_testHintDay, day)) return false;
      _testHintDay = day;
      return true;
    }

    try {
      return await _settingsRepository.claimFlipHint(uid, dayIndex);
    } catch (error) {
      debugPrint('Не удалось сохранить показ подсказки: $error');
      return false;
    }
  }

  /// Переворачивает карточку (английский ↔ русский).
  void toggleCardSide() {
    if (state is SwipeLoaded) {
      final currentState = state as SwipeLoaded;
      emit(currentState.copyWith(isFront: !currentState.isFront));
    }
  }

  /// Обновляет список доступных слов и актуальные настройки/статистику.
  Future<void> refreshWords() async {
    await loadWords();
  }

  /// Сбрасывает локальное состояние кубита при выходе из аккаунта.
  void reset() {
    _testHintDay = null;
    _loadVersion++;
    _sessionChecks = 0;
    _sessionKnowCount = 0;
    _sessionLearnCount = 0;
    emit(const SwipeLoading());
  }

  @override
  Future<void> close() async {
    await _cloudUpdatesSub?.cancel();
    return super.close();
  }
}
