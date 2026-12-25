import 'package:equatable/equatable.dart';
import 'word.dart';
import 'word_progress.dart';

/// Фильтр только для новых карточек. Статусы слов и расписание не меняет.
class CardPlan extends Equatable {
  static const levels = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];

  final String level;
  final Set<int> missed;
  final bool autoChecks;
  final bool fromTest;

  const CardPlan.beginner()
    : level = 'a1',
      missed = const {},
      autoChecks = true,
      fromTest = false;

  CardPlan(this.level, [Iterable<int> missed = const []])
    : assert(levels.contains(level)),
      autoChecks = true,
      fromTest = true,
      missed = Set.unmodifiable(missed);

  const CardPlan._(this.level, this.missed, this.autoChecks, this.fromTest);

  CardPlan withOptions({bool? autoChecks, bool? fromTest}) => CardPlan._(
    level,
    missed,
    autoChecks ?? this.autoChecks,
    fromTest ?? this.fromTest,
  );

  static CardPlan? fromMap(Map? data) {
    final level = data?['level'];
    if (level is! String || !levels.contains(level)) return null;
    final ids = data?['missed'];
    return CardPlan(
      level,
      ids is List ? ids.whereType<int>() : const [],
    ).withOptions(
      autoChecks: data?['autoChecks'] != false,
      fromTest: data?['fromTest'] ?? (level != 'a1'),
    );
  }

  Map<String, dynamic> toMap() => {
    'level': level,
    'missed': missed.toList(),
    'autoChecks': autoChecks,
    'fromTest': fromTest,
  };

  /// Предполагаемое знание не является записью об изучении слова.
  bool isFamiliar(Word word, WordStatus status) =>
      status == WordStatus.unseen && !includes(word);

  bool includes(Word word) =>
      missed.contains(word.id) ||
      levels.indexOf(word.level.toLowerCase()) >= levels.indexOf(level);

  /// Если пользователь выбрал уровень ниже рекомендации, сложные
  /// слова из теста дождутся своей очереди вместе с остальными.
  bool prioritize(Word word) =>
      missed.contains(word.id) &&
      levels.indexOf(word.level.toLowerCase()) <= levels.indexOf(level);

  /// Сначала закрываем пробелы, дальше движемся от простых уровней к сложным.
  List<Word> deck(List<Word> words, Map<int, WordProgress> progress) {
    final gaps = <Word>[];
    final groups = {for (final code in levels) code: <Word>[]};
    for (final word in words) {
      if ((progress[word.id]?.status ?? WordStatus.unseen) !=
          WordStatus.unseen) {
        continue;
      }
      if (prioritize(word)) {
        gaps.add(word);
      } else if (includes(word)) {
        groups[word.level.toLowerCase()]?.add(word);
      }
    }
    return [...gaps, ...groups.values.expand((group) => group)];
  }

  @override
  List<Object?> get props => [level, missed, autoChecks, fromTest];
}
