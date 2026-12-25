import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/features/placement/placement_bank.dart';
import 'package:my_english_app/features/placement/placement_test.dart';

void main() {
  final words =
      (jsonDecode(File('assets/words.json').readAsStringSync()) as List)
          .map((raw) => Word.fromJson(raw))
          .toList();

  test('Банк заданий совпадает со словарём, в вопросе один верный вариант', () {
    final pools = <String, int>{};
    for (final entry in placementBank.entries) {
      final word = words.singleWhere((w) => w.en == entry.key);
      final question = PlacementQuestion(word, entry.value, Random(5));
      expect(question.options.toSet(), hasLength(4));
      final isTranslation = question.sentence == null;
      expect(
        question.options[question.answer],
        isTranslation ? word.ru : word.en,
      );
      if (!isTranslation) expect(question.sentence, contains('___'));
      pools.update(
        '${word.level}-$isTranslation',
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    }
    expect(pools, hasLength(10));
    expect(pools.values, everyElement(6));
  });

  test('Все стартовые уровни достижимы, задания не повторяются', () {
    for (var level = 0; level < 6; level++) {
      final session = PlacementTest(words, Random(level));
      final ids = <int>{};
      while (!session.finished) {
        final question = session.question;
        expect(ids.add(question.word.id), isTrue);
        expect(session.numberInStage, lessThanOrEqualTo(4));
        final pass = CardPlan.levels.indexOf(question.word.level) < level;
        session.answer(pass ? question.answer : null);
      }
      expect(session.result.level, CardPlan.levels[level]);
      expect(session.total, 4 * min(level + 1, 5));
      expect(session.result.missed.length, level == 5 ? 0 : 4);
    }
  });

  test('Проверка всех 128 последовательностей на одной ступени', () {
    final pool = words
        .where((word) => placementBank.containsKey(word.en))
        .toList();
    for (var pattern = 0; pattern < 128; pattern++) {
      final session = PlacementTest(pool, Random(pattern));
      var hits = 0;
      for (var i = 0; i < 7; i++) {
        final right = (pattern & (1 << i)) != 0;
        if (right) hits++;
        if (session.scores.isNotEmpty) continue;
        final correct = session.question.answer;
        session.answer(right ? correct : (correct + 1) % 4);
      }
      final passed = (pattern & 15) == 15 || hits >= 5;
      expect(session.scores.single.total, inInclusiveRange(4, 7));
      expect(session.finished, !passed);
      if (passed) expect(session.question.word.level, 'a2');
    }
  });

  test('При пограничном результате тест занимает максимум 35 вопросов', () {
    final session = PlacementTest(words, Random(3));
    while (!session.finished) {
      expect(session.total, lessThan(35));
      session.answer(
        session.numberInStage <= 2 ? null : session.question.answer,
      );
    }
    expect(session.total, 35);
    expect(session.result.level, 'c2');
    expect(session.result.missed, hasLength(10));
  });

  test(
    'Фильтр пропускает лёгкие слова, оставляет пробелы и не трогает повторения',
    () {
      final plan = CardPlan('b1', [1, 2]);
      final progress = {
        2: const WordProgress(wordId: 2, status: WordStatus.learning),
        3: const WordProgress(wordId: 3, status: WordStatus.review),
        4: const WordProgress(wordId: 4, status: WordStatus.mastered),
      };
      final deck = plan.deck(words, progress);
      expect(deck.first.id, 1);
      expect(deck[1].level, 'b1');
      expect(deck.skip(1).any((w) => w.level.startsWith('a')), isFalse);
      expect(deck.any((w) => progress.containsKey(w.id)), isFalse);
      expect(deck.map((w) => w.id).toSet().length, deck.length);
      expect(
        const CardPlan.beginner().deck(words, progress).length,
        words.length - 3,
      );
      expect(CardPlan.fromMap(plan.toMap()), plan);
      expect(CardPlan.fromMap({'level': 'x'}), isNull);
      final hard = words.firstWhere((w) => w.level == 'c1');
      final adjusted = CardPlan('a1', [hard.id]).deck(words, progress);
      expect(adjusted.first.level, 'a1');
      expect(adjusted, contains(hard));
    },
  );
}
