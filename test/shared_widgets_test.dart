import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/shared/widgets/app_button.dart';
import 'package:my_english_app/shared/widgets/progress_bar.dart';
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
    'В словаре есть статус и транскрипция, в результатах только пара слов',
    (tester) async {
      for (final (status, icon) in [
        (WordStatus.unseen, Icons.circle_outlined),
        (WordStatus.learning, Icons.menu_book_rounded),
        (WordStatus.review, Icons.menu_book_rounded),
        (WordStatus.mastered, Icons.check_circle_rounded),
      ]) {
        await tester.pumpWidget(
          screen(WordCard.dictionary(word: word, status: status)),
        );
        expect(find.text('/bʊk/ · noun'), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
      }
      await tester.pumpWidget(screen(const WordCard.result(word: word)));
      expect(find.text(word.en), findsOneWidget);
      expect(find.text(word.ru), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      expect(find.textContaining(word.transcription), findsNothing);
    },
  );
}
