import 'package:equatable/equatable.dart';
import 'package:my_english_app/core/srs/study_day.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/vocabulary_counts.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';

/// Режим группировки словаря на главном экране.
enum DictionaryFilterMode { byLevel, byTopic }

/// Базовое состояние экрана словаря.
abstract class DictionaryState extends Equatable {
  const DictionaryState();

  @override
  List<Object?> get props => [];
}

/// Загрузка словаря.
class DictionaryLoading extends DictionaryState {
  const DictionaryLoading();
}

/// Загруженное состояние словаря с прогрессом, режимом и фильтрами.
class DictionaryLoaded extends DictionaryState {
  static const Object _unset = Object();

  final List<Word> allWords;
  final Map<int, WordProgress> progressMap;
  final List<String> availableTopics;
  final DictionaryFilterMode filterMode;
  final String? selectedLevel;
  final String? selectedTopic;
  final String searchQuery;
  final StudyDay studyDay;
  final CardPlan cardPlan;

  DictionaryLoaded({
    required this.allWords,
    required this.progressMap,
    required this.availableTopics,
    this.filterMode = DictionaryFilterMode.byLevel,
    this.selectedLevel,
    this.selectedTopic,
    this.searchQuery = '',
    this.studyDay = const StudyDay(),
    this.cardPlan = const CardPlan.beginner(),
  });

  /// Возвращает текущий статус изучения слова [wordId].
  WordStatus statusOf(int wordId) =>
      progressMap[wordId]?.status ?? WordStatus.unseen;

  /// Общее количество ещё не изученных слов (`unseen`).
  int get unseenWordsCount =>
      allWords.where((word) => statusOf(word.id) == WordStatus.unseen).length;

  bool isFamiliar(Word word) => cardPlan.isFamiliar(word, statusOf(word.id));
  String get familiarLabel =>
      cardPlan.fromTest ? 'Знакомо по тесту' : 'Знакомо по уровню';

  /// В словаре остаются все слова, в обучении учитываем выбранный старт.
  int get availableCardCount => allWords
      .where(
        (word) =>
            statusOf(word.id) == WordStatus.unseen && cardPlan.includes(word),
      )
      .length;

  VocabularyCounts _count(Iterable<Word> words) {
    var total = 0;
    var mastered = 0;
    var familiar = 0;
    for (final word in words) {
      total++;
      if (statusOf(word.id) == WordStatus.mastered) {
        mastered++;
      } else if (isFamiliar(word)) {
        familiar++;
      }
    }
    return VocabularyCounts(
      total: total,
      mastered: mastered,
      familiar: familiar,
    );
  }

  late final vocabulary = _count(allWords);

  VocabularyCounts countsForLevel(String level) {
    final key = level.toLowerCase();
    return _count(allWords.where((w) => w.level.toLowerCase() == key));
  }

  VocabularyCounts countsForTopic(String topic) {
    final key = topic.toLowerCase();
    return _count(allWords.where((w) => w.topic.toLowerCase() == key));
  }

  /// Количество слов, готовых к повторению в Квизе и Написании сегодня.
  int get dueForReviewCount {
    final now = studyDay.now();
    return allWords.where((word) {
      final progress = progressMap[word.id];
      if (progress == null) return false;
      return ProgressRepositoryImpl.isWordDueForReview(progress, now);
    }).length;
  }

  // Все три вкладки и счётчик уровня используют один проход по словарю.
  late final _selection = _groupSelection();

  List<Word> get learningWordsFiltered => _selection.learning;
  List<Word> get masteredWordsFiltered => _selection.mastered;
  List<Word> get familiarWordsFiltered => _selection.familiar;
  late final knownWordsFiltered = List<Word>.unmodifiable([
    ...masteredWordsFiltered,
    ...familiarWordsFiltered,
  ]);
  List<Word> get newWordsFiltered => _selection.unseen;
  int get totalWordsInSelection => _selection.total;
  int get knownWordsInSelection => _selection.knownTotal;

  ({
    List<Word> learning,
    List<Word> mastered,
    List<Word> familiar,
    List<Word> unseen,
    int total,
    int knownTotal,
  })
  _groupSelection() {
    final level = selectedLevel?.toLowerCase();
    final topic = selectedTopic?.toLowerCase();
    final query = searchQuery.trim().toLowerCase();
    final learning = <Word>[];
    final mastered = <Word>[];
    final familiar = <Word>[];
    final unseen = <Word>[];
    var total = 0;
    var knownTotal = 0;

    for (final word in allWords) {
      if (level != null && word.level.toLowerCase() != level) continue;
      if (topic != null && word.topic.toLowerCase() != topic) continue;
      final status = statusOf(word.id);
      // Поиск влияет на вкладки, но не на прогресс в заголовке.
      total++;
      final estimated = cardPlan.isFamiliar(word, status);
      if (status == WordStatus.mastered || estimated) knownTotal++;
      if (query.isNotEmpty &&
          !word.en.toLowerCase().contains(query) &&
          !word.ru.toLowerCase().contains(query)) {
        continue;
      }
      switch (status) {
        case WordStatus.learning || WordStatus.review:
          learning.add(word);
        case WordStatus.mastered:
          mastered.add(word);
        case WordStatus.unseen:
          (estimated ? familiar : unseen).add(word);
      }
    }
    return (
      learning: List<Word>.unmodifiable(learning),
      mastered: List<Word>.unmodifiable(mastered),
      familiar: List<Word>.unmodifiable(familiar),
      unseen: List<Word>.unmodifiable(unseen),
      total: total,
      knownTotal: knownTotal,
    );
  }

  DictionaryLoaded copyWith({
    List<Word>? allWords,
    Map<int, WordProgress>? progressMap,
    List<String>? availableTopics,
    DictionaryFilterMode? filterMode,
    Object? selectedLevel = _unset,
    Object? selectedTopic = _unset,
    String? searchQuery,
    StudyDay? studyDay,
    CardPlan? cardPlan,
  }) {
    return DictionaryLoaded(
      allWords: allWords ?? this.allWords,
      progressMap: progressMap ?? this.progressMap,
      availableTopics: availableTopics ?? this.availableTopics,
      filterMode: filterMode ?? this.filterMode,
      selectedLevel: identical(selectedLevel, _unset)
          ? this.selectedLevel
          : selectedLevel as String?,
      selectedTopic: identical(selectedTopic, _unset)
          ? this.selectedTopic
          : selectedTopic as String?,
      searchQuery: searchQuery ?? this.searchQuery,
      studyDay: studyDay ?? this.studyDay,
      cardPlan: cardPlan ?? this.cardPlan,
    );
  }

  @override
  List<Object?> get props => [
    allWords,
    progressMap,
    availableTopics,
    filterMode,
    selectedLevel,
    selectedTopic,
    searchQuery,
    studyDay,
    cardPlan,
  ];
}

/// Ошибка загрузки словаря.
class DictionaryError extends DictionaryState {
  final String message;

  const DictionaryError([this.message = 'Ошибка загрузки словаря']);

  @override
  List<Object?> get props => [message];
}
