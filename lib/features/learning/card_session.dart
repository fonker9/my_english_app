import 'dart:async';
import 'dart:math';
import 'package:my_english_app/core/srs/srs_engine.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/user_stats.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';

enum CardSource { newWord, automatic, dictionary }

/// Общие правила для свайпов и уточнения статуса из словаря.
abstract final class CardSession {
  static const checksPerDay = 2;

  static ({List<Word> words, Set<int> checkIds}) build({
    required List<Word> words,
    required Map<int, WordProgress> progress,
    required CardPlan plan,
    required UserStats stats,
    required String uid,
    required DateTime now,
    required int goal,
  }) {
    final deck = plan.deck(words, progress);
    final ids = <int>{};
    final done = stats.todayChecks.clamp(0, checksPerDay);
    if (plan.autoChecks && plan.level != 'a1' && done < checksPerDay) {
      // Перемешиваем один и тот же исходный набор, затем исключаем
      // отвеченные. При повторном входе оставшиеся проверки не меняются.
      final seed = now.year * 10000 + now.month * 100 + now.day;
      final random = Random(
        uid.codeUnits.fold<int>(
          seed,
          (h, code) => (h * 31 + code) & 0x7fffffff,
        ),
      );
      final pool = words.where((word) => !plan.includes(word)).toList()
        ..shuffle(random);
      final checks = pool
          .where(
            (w) =>
                (progress[w.id]?.status ?? WordStatus.unseen) ==
                WordStatus.unseen,
          )
          .take(checksPerDay - done)
          .toList();
      // Вставляем с конца, чтобы индексы относились только к новым словам.
      for (var i = checks.length - 1; i >= 0; i--) {
        final slot = (done + i + 1) * goal ~/ (checksPerDay + 1);
        final index = (slot - stats.todayNewWords).clamp(0, deck.length);
        deck.insert(index, checks[i]);
        ids.add(checks[i].id);
      }
    }
    return (words: deck, checkIds: Set<int>.unmodifiable(ids));
  }

  static ({WordProgress word, UserStats stats})? record(
    ProgressRepository repository,
    String uid,
    int wordId, {
    required bool known,
    required CardSource source,
  }) {
    final current = repository.getLocalWordProgress(uid, wordId);
    if (current != null && current.status != WordStatus.unseen) return null;
    final now = repository.studyDay.now();
    final stats = SrsEngine.resetDailyCountersIfNeeded(
      repository.getLocalStats(uid),
      now,
    );
    final automatic = source == CardSource.automatic;
    if (automatic && stats.todayChecks >= checksPerDay) return null;

    final word = WordProgress(
      wordId: wordId,
      status: known ? WordStatus.mastered : WordStatus.learning,
      firstSeen: current?.firstSeen ?? now,
      lastReviewed: now,
      nextReview: known ? null : now.add(const Duration(days: 1)),
    );
    final added = !known && source == CardSource.newWord;
    final updated = SrsEngine.markStudyActivity(stats, now).copyWith(
      todayNewWords: stats.todayNewWords + (added ? 1 : 0),
      todayChecks: stats.todayChecks + (automatic ? 1 : 0),
      totalWordsLearned: stats.totalWordsLearned + (known ? 1 : 0),
    );
    unawaited(repository.updateWordProgress(uid, word));
    unawaited(repository.updateStats(uid, updated));
    return (word: word, stats: updated);
  }
}
