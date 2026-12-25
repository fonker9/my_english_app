import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/data/models/vocabulary_counts.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';
import 'package:my_english_app/shared/widgets/vocabulary_bar.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

void main() {
  const word = Word(
    id: 1,
    en: 'book',
    ru: 'книга',
    level: 'a1',
    transcription: '/bʊk/',
    partOfSpeech: 'noun',
  );

  Widget screen(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('Доли изученных и знакомых слов используют общий знаменатель', (
    tester,
  ) async {
    await tester.pumpWidget(
      screen(
        const SizedBox(
          width: 300,
          child: VocabularyBar(
            counts: VocabularyCounts(total: 30, mastered: 5, familiar: 15),
            familiarLabel: 'Знакомо по тесту',
          ),
        ),
      ),
    );
    double width(Color color) => tester
        .getSize(
          find.descendant(
            of: find.byType(VocabularyBar),
            matching: find.byWidgetPredicate(
              (w) => w is ColoredBox && w.color == color,
            ),
          ),
        )
        .width;
    expect(width(AppColors.success), 50);
    expect(width(AppColors.familiar), 150);
    expect(width(AppColors.background), 100);
  });

  testWidgets('Кнопка блокирует нажатия при загрузке и без обработчика', (
    tester,
  ) async {
    var presses = 0;
    Future<void> show({bool loading = false, bool enabled = true}) {
      return tester.pumpWidget(
        screen(
          AppButton(
            label: 'Войти',
            onPressed: enabled ? () => presses++ : null,
            isLoading: loading,
          ),
        ),
      );
    }

    await show();
    await tester.tap(find.text('Войти'));
    expect(presses, 1);
    await show(loading: true);
    await tester.tap(find.byType(CircularProgressIndicator));
    await show(enabled: false);
    await tester.tap(find.text('Войти'));
    expect(presses, 1);
  });

  testWidgets('Прогресс ограничен даже при нулевой или превышенной цели', (
    tester,
  ) async {
    for (final (current, total, expected) in [
      (0, 0, 0.0),
      (-1, 4, 0.0),
      (1, 4, 0.25),
      (6, 5, 1.0),
    ]) {
      await tester.pumpWidget(
        screen(ProgressBar(current: current, total: total)),
      );
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, expected);
    }
  });

  testWidgets(
    'Статус в словаре передаётся полосой и озвучивается без значка кнопки',
    (tester) async {
      for (final (status, color, label) in [
        (WordStatus.unseen, AppColors.surface, 'Новое слово'),
        (WordStatus.learning, AppColors.primary, 'На изучении'),
        (WordStatus.review, AppColors.primary, 'На изучении'),
        (WordStatus.mastered, AppColors.success, 'Изучено'),
      ]) {
        await tester.pumpWidget(
          screen(WordCard.dictionary(word: word, status: status)),
        );
        expect(find.text('/bʊk/ · noun'), findsOneWidget);
        expect(find.byType(Icon), findsNothing);
        expect(find.bySemanticsLabel(RegExp(label)), findsOneWidget);
        final card = tester.widget<Container>(
          find.descendant(
            of: find.byType(WordCard),
            matching: find.byType(Container),
          ),
        );
        final decoration = card.decoration! as BoxDecoration;
        expect((decoration.border! as Border).left.color, color);
        expect(
          tester.getTopLeft(find.text(word.ru)).dx,
          greaterThan(tester.getTopRight(find.text(word.en)).dx),
        );
      }
      await tester.pumpWidget(screen(const WordCard.result(word: word)));
      expect(find.text(word.en), findsOneWidget);
      expect(find.text(word.ru), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      expect(find.textContaining(word.transcription), findsNothing);
    },
  );

  testWidgets('На узкой карточке длинный перевод переносится под слово', (
    tester,
  ) async {
    const longWord = Word(
      id: 2,
      en: 'appointment',
      ru: 'договорённость о встрече',
      level: 'b1',
    );
    await tester.pumpWidget(
      screen(
        const SizedBox(
          width: 240,
          child: WordCard.dictionary(word: longWord, status: WordStatus.unseen),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text(longWord.ru)).dy,
      greaterThan(tester.getBottomLeft(find.text(longWord.en)).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
