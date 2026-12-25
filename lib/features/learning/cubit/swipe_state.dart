import 'package:equatable/equatable.dart';
import 'package:my_english_app/data/models/word.dart';

/// Базовое состояние экрана свайп-карточек.
abstract class SwipeState extends Equatable {
  const SwipeState();

  @override
  List<Object?> get props => [];
}

/// Загрузка слов и прогресса.
class SwipeLoading extends SwipeState {
  const SwipeLoading();
}

/// Ошибка загрузки слов.
class SwipeError extends SwipeState {
  final String message;

  const SwipeError([this.message = 'Ошибка при загрузке слов']);

  @override
  List<Object?> get props => [message];
}

/// Активная сессия свайп-карточек.
class SwipeLoaded extends SwipeState {
  final List<Word> words;
  final Set<int> checkIds;
  bool get isCheck => checkIds.contains(words[currentIndex].id);
  final int currentIndex;
  final int learnedCount;
  final int dailyGoal;
  final bool isFront;
  final String nickname;

  const SwipeLoaded({
    required this.words,
    this.checkIds = const {},
    required this.currentIndex,
    required this.learnedCount,
    required this.dailyGoal,
    required this.isFront,
    required this.nickname,
  });

  SwipeLoaded copyWith({
    List<Word>? words,
    int? currentIndex,
    int? learnedCount,
    int? dailyGoal,
    bool? isFront,
    String? nickname,
  }) {
    return SwipeLoaded(
      words: words ?? this.words,
      checkIds: checkIds,
      currentIndex: currentIndex ?? this.currentIndex,
      learnedCount: learnedCount ?? this.learnedCount,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      isFront: isFront ?? this.isFront,
      nickname: nickname ?? this.nickname,
    );
  }

  @override
  List<Object?> get props => [
        words,
        checkIds,
        currentIndex,
        learnedCount,
        dailyGoal,
        isFront,
        nickname,
      ];
}

/// Дневной план по новым словам выполнен или карточки сессии закончились.
class SwipeFinished extends SwipeState {
  final int learnedCount;
  final int dailyGoal;
  final int sessionKnowCount;
  final int sessionLearnCount;
  final int sessionChecks;

  const SwipeFinished({
    required this.learnedCount,
    required this.dailyGoal,
    this.sessionKnowCount = 0,
    this.sessionLearnCount = 0,
    this.sessionChecks = 0,
  });

  bool get goalReached => learnedCount >= dailyGoal;
  bool get hasSession => sessionKnowCount > 0 || sessionLearnCount > 0;

  @override
  List<Object?> get props => [
        learnedCount,
        dailyGoal,
        sessionKnowCount,
        sessionLearnCount,
        sessionChecks,
      ];
}

/// В базе больше нет новых (unseen) слов.
class SwipeEmpty extends SwipeState {
  const SwipeEmpty();
}
