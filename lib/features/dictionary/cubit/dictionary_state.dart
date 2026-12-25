import 'package:equatable/equatable.dart';
import 'package:my_english_app/core/srs/study_day.dart';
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

  DictionaryLoaded({
    required this.allWords,
    required this.progressMap,
    required this.availableTopics,
    this.filterMode = DictionaryFilterMode.byLevel,
    this.selectedLevel,
    this.selectedTopic,
    this.searchQuery = '',
    this.studyDay = const StudyDay(),
  });

  /// Возвращает текущий статус изучения слова [wordId].
  WordStatus statusOf(int wordId) =>
      progressMap[wordId]?.status ?? WordStatus.unseen;

  /// Общее количество ещё не изученных слов (`unseen`).
  int get unseenWordsCount =>
      allWords.where((word) => statusOf(word.id) == WordStatus.unseen).length;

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
  List<Word> get newWordsFiltered => _selection.unseen;
  int get totalWordsInSelection => _selection.total;
  int get masteredWordsInSelection => _selection.masteredTotal;

  ({
    List<Word> learning,
    List<Word> mastered,
    List<Word> unseen,
    int total,
    int masteredTotal,
  })
  _groupSelection() {
    final level = selectedLevel?.toLowerCase();
    final topic = selectedTopic?.toLowerCase();
    final query = searchQuery.trim().toLowerCase();
    final learning = <Word>[];
    final mastered = <Word>[];
    final unseen = <Word>[];
    var total = 0;
    var masteredTotal = 0;

    for (final word in allWords) {
      if (level != null && word.level.toLowerCase() != level) continue;
      if (topic != null && word.topic.toLowerCase() != topic) continue;
      final status = statusOf(word.id);
      // Поиск влияет на вкладки, но не на прогресс в заголовке.
      total++;
      if (status == WordStatus.mastered) masteredTotal++;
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
          unseen.add(word);
      }
    }
    return (
      learning: List<Word>.unmodifiable(learning),
      mastered: List<Word>.unmodifiable(mastered),
      unseen: List<Word>.unmodifiable(unseen),
      total: total,
      masteredTotal: masteredTotal,
    );
  }

  /// Количество всех слов для уровня [level].
  int totalWordsForLevel(String level) {
    final normalized = level.toLowerCase();
    return allWords.where((w) => w.level.toLowerCase() == normalized).length;
  }

  /// Количество изученных (`mastered`) слов для уровня [level].
  int masteredWordsForLevel(String level) {
    final normalized = level.toLowerCase();
    return allWords
        .where(
          (w) =>
              w.level.toLowerCase() == normalized &&
              statusOf(w.id) == WordStatus.mastered,
        )
        .length;
  }

  /// Количество всех слов для темы [topic].
  int totalWordsForTopic(String topic) {
    final normalized = topic.toLowerCase();
    return allWords.where((w) => w.topic.toLowerCase() == normalized).length;
  }

  /// Количество изученных (`mastered`) слов для темы [topic].
  int masteredWordsForTopic(String topic) {
    final normalized = topic.toLowerCase();
    return allWords
        .where(
          (w) =>
              w.topic.toLowerCase() == normalized &&
              statusOf(w.id) == WordStatus.mastered,
        )
        .length;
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
  ];
}

/// Ошибка загрузки словаря.
class DictionaryError extends DictionaryState {
  final String message;

  const DictionaryError([this.message = 'Ошибка загрузки словаря']);

  @override
  List<Object?> get props => [message];
}
