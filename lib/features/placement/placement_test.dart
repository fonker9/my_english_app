import 'dart:math';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/word.dart';
import 'placement_bank.dart';

class PlacementQuestion {
  final Word word;
  final String? sentence;
  final List<String> options;
  final int answer;

  PlacementQuestion._(this.word, this.sentence, this.options, this.answer);

  factory PlacementQuestion(Word word, PlacementItem item, Random random) {
    final answer = item.sentence == null ? word.ru : word.en;
    final options = [answer, ...item.alternatives]..shuffle(random);
    return PlacementQuestion._(
      word,
      item.sentence,
      List.unmodifiable(options),
      options.indexOf(answer),
    );
  }
}

/// Определяет первый уровень, который пока рано пропускать.
/// C2 остаётся для изучения даже при безошибочном прохождении C1.
class PlacementTest {
  final List<List<PlacementQuestion>> _stages;
  int _level = 0;
  int _answered = 0;
  int _correct = 0;
  final _missed = <int>{};
  int get total => _scores.fold(0, (n, score) => n + score.total) + _answered;
  final _scores = <({int correct, int total})>[];
  List<({int correct, int total})> get scores => List.unmodifiable(_scores);
  bool _finished = false;
  bool get finished => _finished;
  int get numberInStage => _answered + 1;
  PlacementQuestion get question => _stages[_level][_answered];
  CardPlan get result => CardPlan(CardPlan.levels[_level], _missed);

  PlacementTest(List<Word> words, Random random)
    : _stages = [
        for (final level in CardPlan.levels.take(CardPlan.levels.length - 1))
          _stage(words, level, random),
      ];

  static List<PlacementQuestion> _stage(
    List<Word> words,
    String level,
    Random random,
  ) {
    final translations = <PlacementQuestion>[];
    final sentences = <PlacementQuestion>[];
    for (final word in words) {
      if (word.level.toLowerCase() != level) continue;
      final item = placementBank[word.en];
      if (item == null) continue;
      final pool = item.sentence == null ? translations : sentences;
      pool.add(PlacementQuestion(word, item, random));
    }
    if (translations.length < 4 || sentences.length < 4) {
      throw StateError('Не хватает заданий для $level');
    }
    translations.shuffle(random);
    sentences.shuffle(random);
    // В первых четырёх вопросах поровну перевода и контекста.
    return [
      translations[0],
      sentences[0],
      translations[1],
      sentences[1],
      translations[2],
      sentences[2],
      random.nextBool() ? translations[3] : sentences[3],
    ];
  }

  /// null означает «Не знаю». Не даём случайному удачному ответу
  /// перекрыть пробелы на предыдущем уровне.
  void answer(int? index) {
    if (_finished) return;
    if (index == question.answer) {
      _correct++;
    } else {
      _missed.add(question.word.id);
    }
    _answered++;
    if (_answered < 4) return;

    // 4/4 — уверенный проход. В остальных случаях до 5 верных
    // или 3 ошибок. Это максимум 7 вопросов на ступень.
    final passed = (_answered == 4 && _correct == 4) || _correct == 5;
    if (!passed && _answered - _correct < 3) return;
    _scores.add((correct: _correct, total: _answered));
    if (passed) _level++;
    _finished = !passed || _level == _stages.length;
    _answered = 0;
    _correct = 0;
  }
}
