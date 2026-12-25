import 'dart:async';
import 'dart:math';
import 'package:my_english_app/core/srs/srs_engine.dart';
import 'package:my_english_app/core/srs/study_day.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';

/// Общие правила отбора слов и записи ответов в квизе и написании.
class ReviewSession {
  ReviewSession(this._repository);

  final ProgressRepository _repository;
  late StudyDay _day;
  Map<int, WordProgress> _progress = {};
  bool _practice = false;

  Future<List<Word>> start({
    required String uid,
    required List<Word> allWords,
    required int limit,
    required Random random,
    List<Word>? mistakes,
  }) async {
    // У тренировки ошибок своя очередь. Даже дневные счётчики не сбрасываем.
    _day = _repository.studyDay;
    _practice = mistakes != null;
    if (mistakes != null) return List.of(mistakes)..shuffle(random);

    _progress = Map.of(await _repository.loadAllProgress(uid));
    final stats = await _repository.loadStats(uid);
    if (!identical(_day, _repository.studyDay)) return [];
    final now = _day.now();
    final reset = SrsEngine.resetDailyCountersIfNeeded(stats, now);
    if (reset != stats) await _repository.updateStats(uid, reset);

    final due = allWords.where((word) {
      final entry = _progress[word.id];
      return entry != null &&
          ProgressRepositoryImpl.isWordDueForReview(entry, now);
    }).toList()..shuffle(random);
    return due.take(limit).toList();
  }

  void recordAnswer(String uid, Word word, bool isCorrect) {
    if (_practice || !identical(_day, _repository.studyDay)) return;

    final now = _day.now();
    final current = _progress[word.id]!;
    final updated = SrsEngine.processAnswer(
      current: current,
      isCorrect: isCorrect,
      reviewedAt: now,
    );
    _progress[word.id] = updated;
    unawaited(_repository.updateWordProgress(uid, updated));

    final becameMastered =
        current.status != WordStatus.mastered &&
        updated.status == WordStatus.mastered;
    final stats = SrsEngine.resetDailyCountersIfNeeded(
      _repository.getLocalStats(uid),
      now,
    );
    final updatedStats = SrsEngine.markStudyActivity(stats, now).copyWith(
      todayReviews: stats.todayReviews + 1,
      totalQuizCorrect: stats.totalQuizCorrect + (isCorrect ? 1 : 0),
      totalQuizWrong: stats.totalQuizWrong + (isCorrect ? 0 : 1),
      totalWordsLearned: stats.totalWordsLearned + (becameMastered ? 1 : 0),
    );
    unawaited(_repository.updateStats(uid, updatedStats));
  }
}
