import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:my_english_app/app/app.dart';
import 'package:my_english_app/app/splash_screen.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/core/srs/srs_engine.dart';
import 'package:my_english_app/core/srs/study_day.dart';
import 'package:my_english_app/core/sync/sync_service.dart';
import 'package:my_english_app/core/utils/levenshtein.dart';
import 'package:my_english_app/core/utils/russian_plurals.dart';
import 'package:my_english_app/data/models/card_plan.dart';
import 'package:my_english_app/data/models/user_settings.dart';
import 'package:my_english_app/data/models/user_stats.dart';
import 'package:my_english_app/data/models/word.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/repositories/auth_repository.dart';
import 'package:my_english_app/data/repositories/progress_repository.dart';
import 'package:my_english_app/data/repositories/settings_repository.dart';
import 'package:my_english_app/data/repositories/test_day_repository.dart';
import 'package:my_english_app/data/repositories/words_repository.dart';
import 'package:my_english_app/data/sources/asset/asset_words_source.dart';
import 'package:my_english_app/data/sources/local/hive_progress_source.dart';
import 'package:my_english_app/data/sources/local/hive_settings_source.dart';
import 'package:my_english_app/data/sources/remote/firestore_progress_source.dart';
import 'package:my_english_app/features/auth/cubit/auth_cubit.dart';
import 'package:my_english_app/features/auth/cubit/auth_state.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_cubit.dart';
import 'package:my_english_app/features/dictionary/cubit/dictionary_state.dart';
import 'package:my_english_app/features/learning/cubit/quiz_cubit.dart';
import 'package:my_english_app/features/learning/cubit/quiz_state.dart';
import 'package:my_english_app/features/learning/cubit/review_schedule_cubit.dart';
import 'package:my_english_app/features/learning/cubit/swipe_cubit.dart';
import 'package:my_english_app/features/learning/cubit/swipe_state.dart';
import 'package:my_english_app/features/learning/cubit/writing_cubit.dart';
import 'package:my_english_app/features/learning/cubit/writing_state.dart';
import 'package:my_english_app/features/learning/ui/session_result_screen.dart';
import 'package:my_english_app/features/learning/ui/swipe_result_screen.dart';
import 'package:my_english_app/features/learning/ui/swipe_screen.dart';
import 'package:my_english_app/features/notifications/notification_service.dart';
import 'package:my_english_app/features/placement/cubit/placement_cubit.dart';
import 'package:my_english_app/features/placement/cubit/placement_state.dart';
import 'package:my_english_app/features/profile/cubit/profile_cubit.dart';
import 'package:my_english_app/features/profile/cubit/profile_state.dart';
import 'package:my_english_app/features/profile/cubit/study_day_cubit.dart';
import 'package:my_english_app/shared/widgets/word_card.dart';

class _TestAssetBundle extends CachingAssetBundle {
  final String jsonPayload;

  _TestAssetBundle(this.jsonPayload);

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonPayload));
    return ByteData.view(bytes.buffer);
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  final DateTime? currentUserCreatedAt;

  @override
  final String? currentUid;

  @override
  final String? currentDisplayName;

  @override
  final String? currentEmail;

  _FakeAuthRepository({
    this.currentUserCreatedAt,
    this.currentUid = 'user_1',
    this.currentDisplayName = 'Алексей',
    this.currentEmail = 'alex@example.com',
  });

  @override
  Stream<String?> authStateChanges() => Stream.value(currentUid);

  @override
  Future<String> signIn(String email, String password) async =>
      currentUid ?? 'user_1';

  @override
  Future<void> signOut() async {}

  @override
  Future<String> signUp(String email, String password, String nickname) async =>
      currentUid ?? 'user_1';
}

class _FakeWordsRepository implements WordsRepository {
  final List<Word> words;

  _FakeWordsRepository(this.words);

  @override
  Future<List<Word>> getAllWords() async => words;

  @override
  List<String> getAvailableTopics() =>
      words.map((w) => w.topic).toSet().toList();

  @override
  List<Word> getFilteredWords({String? level, String? topic}) {
    return words.where((w) {
      final matchesLevel =
          level == null || w.level.toLowerCase() == level.toLowerCase();
      final matchesTopic =
          topic == null || w.topic.toLowerCase() == topic.toLowerCase();
      return matchesLevel && matchesTopic;
    }).toList();
  }
}

class _FakeProgressRepository implements ProgressRepository {
  @override
  StudyDay get studyDay => const StudyDay();

  final Map<int, WordProgress> progressMap;
  UserStats stats;
  final StreamController<String> _cloudUpdatesController =
      StreamController<String>.broadcast();
  int loadAllCalls = 0;

  _FakeProgressRepository({
    Map<int, WordProgress>? progressMap,
    UserStats? stats,
  })  : progressMap = progressMap ?? {},
        stats = stats ?? UserStats.empty();

  void emitCloudUpdate(String uid) {
    _cloudUpdatesController.add(uid);
  }

  @override
  Stream<String> get cloudUpdates => _cloudUpdatesController.stream;

  @override
  Map<int, WordProgress> getLocalProgress(String uid) => Map.of(progressMap);

  @override
  WordProgress? getLocalWordProgress(String uid, int wordId) => progressMap[wordId];

  @override
  UserStats getLocalStats(String uid) => stats;

  @override
  Future<List<int>> getWordsDueForReview(String uid) async => [];

  @override
  Future<Map<int, WordProgress>> loadAllProgress(String uid) async {
    loadAllCalls++;
    return getLocalProgress(uid);
  }

  @override
  Future<UserStats> loadStats(String uid) async => stats;

  @override
  Future<void> syncWithCloud(String uid) async {}

  @override
  Future<void> updateStats(String uid, UserStats stats) async {
    this.stats = stats;
  }

  @override
  Future<void> updateWordProgress(String uid, WordProgress progress) async {
    progressMap[progress.wordId] = progress;
  }
}

class _FakeSettingsRepository implements SettingsRepository {
  final plans = <String, CardPlan>{};

  @override
  CardPlan? cardPlan(String uid) => plans[uid];

  @override
  Future<void> saveCardPlan(String uid, CardPlan plan) async {
    plans[uid] = plan;
  }

  final hints = <(String, int)>{};

  @override
  Future<bool> claimFlipHint(String uid, int dayIndex) async =>
      hints.add((uid, dayIndex));

  UserSettings settings;

  _FakeSettingsRepository(this.settings);

  @override
  Future<UserSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings settings) async {
    this.settings = settings;
  }
}

void main() {
  group('Заставка при запуске', () {
    tearDown(() => sl.reset());

    testWidgets('Книга и Memora плавно появляются при запуске', (tester) async {
      await tester.pumpWidget(SplashScreen(
        initialize: () async {
          final guest = _FakeAuthRepository(currentUid: null);
          sl.registerFactory(() => AuthCubit(guest));
        },
        child: const MyApp(),
      ));

      final logo = find.byType(SvgPicture);
      final fade = find.ancestor(of: logo, matching: find.byType(FadeTransition));
      double opacity() => tester.widget<FadeTransition>(fade.first).opacity.value;
      expect(opacity(), 0);
      await tester.pump(const Duration(milliseconds: 300));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(
        find.descendant(of: fade.first, matching: find.text('Memora')),
        findsOneWidget,
      );
      expect(find.byType(MyApp), findsNothing);

      await tester.pumpAndSettle();
      expect(logo, findsNothing);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.title, 'Memora');
      expect(find.text('Вход'), findsOneWidget);
    });

    testWidgets('Ждёт сервисы и открывает главную с сохранённой сессией', (
      tester,
    ) async {
      final ready = Completer<void>();
      await tester.pumpWidget(SplashScreen(
        initialize: () async {
          await ready.future;
          final auth = _FakeAuthRepository();
          final progress = _FakeProgressRepository();
          final words = _FakeWordsRepository([]);
          sl.registerFactory(() => AuthCubit(auth));
          sl.registerFactory(() => ProfileCubit(progress, auth));
          sl.registerFactory(() => DictionaryCubit(words, progress, auth));
        },
        child: const MyApp(),
      ));

      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(MyApp), findsNothing);
      ready.complete();
      await tester.pumpAndSettle();
      expect(find.text('Здравствуйте, Алексей'), findsOneWidget);
    });

    testWidgets('При сбое запуска сообщает об ошибке', (tester) async {
      await tester.pumpWidget(SplashScreen(
        initialize: () async => throw StateError('Ошибка запуска'),
        child: const MyApp(),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Не удалось запустить'), findsOneWidget);
      expect(find.byType(MyApp), findsNothing);
    });
  });

  group('SrsEngine', () {
    test('вычисляет интервалы 1 -> 2 -> 4 -> 8 -> 16 -> mastered (-1)', () {
      expect(SrsEngine.nextIntervalDays(0), 1);
      expect(SrsEngine.nextIntervalDays(1), 2);
      expect(SrsEngine.nextIntervalDays(2), 4);
      expect(SrsEngine.nextIntervalDays(3), 8);
      expect(SrsEngine.nextIntervalDays(4), 16);
      expect(SrsEngine.nextIntervalDays(5), -1);
      expect(SrsEngine.nextIntervalDays(10), -1);
    });

    test('processAnswer обновляет прогресс при серии верных ответов и ошибке', () {
      var progress = const WordProgress(wordId: 1, status: WordStatus.learning);

      // 1-й..4-й правильные ответы -> статус review, nextReview != null
      for (var step = 1; step <= 4; step++) {
        progress = SrsEngine.processAnswer(current: progress, isCorrect: true);
        expect(progress.consecutiveCorrect, step);
        expect(progress.totalCorrect, step);
        expect(progress.status, WordStatus.review);
        expect(progress.nextReview, isNotNull);
        expect(progress.isSynced, isFalse);
      }

      // 5-й правильный ответ -> mastered, nextReview сброшен в null
      progress = SrsEngine.processAnswer(current: progress, isCorrect: true);
      expect(progress.consecutiveCorrect, 5);
      expect(progress.totalCorrect, 5);
      expect(progress.status, WordStatus.mastered);
      expect(progress.nextReview, isNull);

      // Ошибка -> сброс серии и возврат в learning
      progress = SrsEngine.processAnswer(current: progress, isCorrect: false);
      expect(progress.consecutiveCorrect, 0);
      expect(progress.totalWrong, 1);
      expect(progress.status, WordStatus.learning);
      expect(progress.nextReview, isNotNull);
    });
  });

  group('Word.fromJson и WordsRepositoryImpl', () {
    test('Word.fromJson корректно парсит минимальный и полный JSON', () {
      final minimal = Word.fromJson(const {
        'id': 1,
        'en': 'apple',
        'ru': 'яблоко',
        'level': 'a1',
      });
      expect(minimal.id, 1);
      expect(minimal.en, 'apple');
      expect(minimal.ru, 'яблоко');
      expect(minimal.level, 'a1');
      expect(minimal.topic, 'general');
      expect(minimal.partOfSpeech, '');
      expect(minimal.transcription, '');
      expect(minimal.example, isNull);

      final full = Word.fromJson(const {
        'id': 2,
        'en': 'journey',
        'ru': 'путешествие',
        'level': 'b1',
        'topic': 'travel',
        'partOfSpeech': 'noun',
        'transcription': '/ˈdʒɜː.ni/',
        'example': 'Have a safe journey.',
        'exampleRu': 'Счастливого пути.',
      });
      expect(full.topic, 'travel');
      expect(full.partOfSpeech, 'noun');
      expect(full.transcription, '/ˈdʒɜː.ni/');
      expect(full.example, 'Have a safe journey.');
      expect(full.exampleRu, 'Счастливого пути.');
    });

    test('WordsRepositoryImpl кэширует слова и фильтрует по уровню и теме', () async {
      final bundle = _TestAssetBundle(
        jsonEncode([
          {'id': 1, 'en': 'apple', 'ru': 'яблоко', 'level': 'a1', 'topic': 'food'},
          {'id': 2, 'en': 'book', 'ru': 'книга', 'level': 'a1', 'topic': 'education'},
          {'id': 3, 'en': 'challenge', 'ru': 'вызов', 'level': 'b2', 'topic': 'work'},
        ]),
      );

      final repo = WordsRepositoryImpl(AssetWordsSource(bundle: bundle));
      final allWords = await repo.getAllWords();

      expect(allWords.length, 3);
      expect(repo.getFilteredWords(level: 'A1').length, 2);
      expect(repo.getFilteredWords(level: 'a1', topic: 'food').single.en, 'apple');
      expect(repo.getAvailableTopics(), ['food', 'education', 'work']);
    });
  });

  group('Hive адаптеры и локальные репозитории', () {
    late Directory tempDir;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('my_english_app_hive_');
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(WordProgressAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(UserStatsAdapter());
      }
      if (!Hive.isAdapterRegistered(2)) {
        Hive.registerAdapter(UserSettingsAdapter());
      }
    });

    tearDownAll(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('Выбор уровня и исключения привязаны к аккаунту в Hive', () async {
      final settings = SettingsRepositoryImpl(HiveSettingsSource());
      const box = HiveSettingsSource.cardPlansBoxName;
      await Hive.openBox<Map>(box);
      expect(settings.cardPlan('first'), isNull);
      final plan = CardPlan('b2', [11, 42]).withOptions(autoChecks: false);
      expect(CardPlan.fromMap({'level': 'b1'})?.autoChecks, isTrue);
      await settings.saveCardPlan('first', plan);
      await settings.saveCardPlan('second', const CardPlan.beginner());
      await Hive.box<Map>(box).close();
      await Hive.openBox<Map>(box);
      expect(settings.cardPlan('first'), plan);
      expect(settings.cardPlan('second'), const CardPlan.beginner());
      expect(settings.cardPlan('third'), isNull);
    });

    test('Подсказка хранится в Hive по аккаунту и дню после перезапуска', () async {
      final settings = SettingsRepositoryImpl(HiveSettingsSource());
      expect(await settings.claimFlipHint('first', 0), isTrue);
      await Hive.box<bool>(HiveSettingsSource.flipHintsBoxName).close();
      expect(await settings.claimFlipHint('first', 0), isFalse);
      expect(await settings.claimFlipHint('second', 0), isTrue);
      expect(await settings.claimFlipHint('first', 1), isTrue);
      expect(await settings.claimFlipHint('first', 1), isFalse);
    });

    test('WordProgressAdapter, UserStatsAdapter и UserSettingsAdapter сохраняют и читают данные', () async {
      final progressBox = await Hive.openBox<WordProgress>('test_progress');
      final statsBox = await Hive.openBox<UserStats>('test_stats');
      final settingsBox = await Hive.openBox<UserSettings>('test_settings');

      final now = DateTime(2026, 11, 16, 12, 30);
      final progressSource = HiveProgressSource(
        progressBox: progressBox,
        statsBox: statsBox,
      );
      final settingsRepo = SettingsRepositoryImpl(
        HiveSettingsSource(box: settingsBox),
      );

      final originalProgress = WordProgress(
        wordId: 42,
        status: WordStatus.review,
        consecutiveCorrect: 3,
        totalCorrect: 4,
        totalWrong: 1,
        lastReviewed: now,
        nextReview: now.add(const Duration(days: 8)),
        firstSeen: now.subtract(const Duration(days: 5)),
        isSynced: true,
      );
      final originalStats = UserStats(
        currentStreak: 5,
        longestStreak: 12,
        lastStudyDate: now,
        todayNewWords: 4,
        todayReviews: 9,
        todayChecks: 2,
        totalWordsLearned: 31,
        totalQuizCorrect: 80,
        totalQuizWrong: 7,
      );
      const originalSettings = UserSettings(
        dailyNewWordsGoal: 15,
        notificationTime: TimeOfDay(hour: 20, minute: 45),
        notificationsEnabled: true,
      );

      await progressSource.putWordProgress('user_1', originalProgress);
      await progressSource.putStats('user_1', originalStats);
      await settingsRepo.saveSettings(originalSettings);

      // Закрываем и переоткрываем боксы для проверки реальной сериализации на диск
      await progressBox.close();
      await statsBox.close();
      await settingsBox.close();

      final reopenedProgressBox = await Hive.openBox<WordProgress>('test_progress');
      final reopenedStatsBox = await Hive.openBox<UserStats>('test_stats');
      final reopenedSettingsBox = await Hive.openBox<UserSettings>('test_settings');

      final reopenedProgressSource = HiveProgressSource(
        progressBox: reopenedProgressBox,
        statsBox: reopenedStatsBox,
      );
      final reopenedSettingsRepo = SettingsRepositoryImpl(
        HiveSettingsSource(box: reopenedSettingsBox),
      );

      expect(reopenedProgressSource.getWordProgress('user_1', 42), originalProgress);
      expect(reopenedProgressSource.getStats('user_1'), originalStats);
      expect(UserStats.fromFirestore(originalStats.toFirestore()), originalStats);
      expect(UserStats.fromFirestore({}).todayChecks, 0);
      expect(await reopenedSettingsRepo.loadSettings(), originalSettings);
    });
  });

  group('Кубиты Фазы 2 (SwipeCubit, DictionaryCubit, ProfileCubit)', () {
    const sampleWords = [
      Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1', topic: 'food'),
      Word(id: 2, en: 'book', ru: 'книга', level: 'a1', topic: 'education'),
      Word(id: 3, en: 'journey', ru: 'путешествие', level: 'b1', topic: 'travel'),
    ];

    test('SwipeCubit загружает unseen слова, обновляет прогресс и достигает цели', () async {
      final progressRepo = _FakeProgressRepository(
        progressMap: {
          3: const WordProgress(wordId: 3, status: WordStatus.learning),
        },
        stats: UserStats(
          todayNewWords: 0,
          lastStudyDate: DateTime.now(),
        ),
      );
      final cubit = SwipeCubit(
        _FakeWordsRepository(sampleWords),
        progressRepo,
        _FakeSettingsRepository(const UserSettings(dailyNewWordsGoal: 1)),
        _FakeAuthRepository(),
      );

      await cubit.loadWords();

      expect(cubit.state, isA<SwipeLoaded>());
      final loaded = cubit.state as SwipeLoaded;
      expect(loaded.words.map((w) => w.id).toList(), [1, 2]);
      expect(loaded.dailyGoal, 1);

      // Свайп влево («Знаю») переводит слово 1 в mastered
      cubit.knowWord();
      expect(progressRepo.progressMap[1]?.status, WordStatus.mastered);
      expect(progressRepo.stats.totalWordsLearned, 1);

      // Свайп вправо («Учу») переводит слово 2 в learning и завершает цель на сегодня
      cubit.notKnowWord();
      expect(progressRepo.progressMap[2]?.status, WordStatus.learning);
      expect(progressRepo.progressMap[2]?.nextReview, isNotNull);
      expect(
        cubit.state,
        const SwipeFinished(
          learnedCount: 1,
          dailyGoal: 1,
          sessionKnowCount: 1,
          sessionLearnCount: 1,
        ),
      );

      await cubit.close();
    });

    test('DictionaryCubit фильтрует слова по 3 секциям, уровню, теме и поиску', () async {
      final progressRepo = _FakeProgressRepository(
        progressMap: {
          2: const WordProgress(wordId: 2, status: WordStatus.review),
          3: const WordProgress(wordId: 3, status: WordStatus.mastered),
        },
      );
      final cubit = DictionaryCubit(
        _FakeWordsRepository(sampleWords),
        progressRepo,
        _FakeAuthRepository(),
      );

      await cubit.loadWords();
      expect(cubit.state, isA<DictionaryLoaded>());

      cubit.selectLevel('A1');
      var loaded = cubit.state as DictionaryLoaded;
      expect(loaded.newWordsFiltered.map((w) => w.id), [1]);
      expect(loaded.learningWordsFiltered.map((w) => w.id), [2]);
      expect(loaded.masteredWordsFiltered, isEmpty);

      cubit.setFilterMode(DictionaryFilterMode.byTopic);
      cubit.selectTopic('travel');
      loaded = cubit.state as DictionaryLoaded;
      expect(loaded.filterMode, DictionaryFilterMode.byTopic);
      expect(loaded.masteredWordsFiltered.map((w) => w.id), [3]);

      cubit.searchWords('путеш');
      loaded = cubit.state as DictionaryLoaded;
      expect(loaded.masteredWordsFiltered.length, 1);

      await cubit.close();
    });

    test('ProfileCubit загружает данные профиля и рассчитывает точность квизов', () async {
      final progressRepo = _FakeProgressRepository(
        progressMap: {
          1: const WordProgress(wordId: 1, status: WordStatus.mastered),
          2: const WordProgress(wordId: 2, status: WordStatus.mastered),
        },
        stats: const UserStats(
          currentStreak: 4,
          longestStreak: 10,
          totalWordsLearned: 1,
          totalQuizCorrect: 15,
          totalQuizWrong: 5,
        ),
      );

      final cubit = ProfileCubit(
        progressRepo,
        _FakeAuthRepository(),
      );

      await cubit.loadProfile();
      expect(cubit.state, isA<ProfileLoaded>());

      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.nickname, 'Алексей');
      expect(loaded.email, 'alex@example.com');
      expect(loaded.stats.totalWordsLearned, 2);
      expect(loaded.accuracyPercent, 75);

      await cubit.close();
    });

    test('AuthCubit проверяет сессию, выполняет вход, регистрацию и выход', () async {
      final guestAuth = AuthCubit(
        _FakeAuthRepository(
          currentUid: null,
          currentDisplayName: null,
          currentEmail: null,
        ),
      );
      guestAuth.checkAuth();
      expect(guestAuth.state, const AuthInitial());

      await guestAuth.signIn('test@mail.ru', '123456');
      expect(guestAuth.state, const AuthSuccess('user_1'));

      await guestAuth.signOut();
      expect(guestAuth.state, const AuthInitial());
      await guestAuth.close();

      final signedInAuth = AuthCubit(
        _FakeAuthRepository(
          currentUid: 'user_42',
          currentDisplayName: 'Мария',
          currentEmail: 'maria@mail.ru',
        ),
      );
      signedInAuth.checkAuth();
      expect(signedInAuth.state, const AuthSuccess('user_42'));
      await signedInAuth.close();
    });
  });

  group('Фаза 3 (RussianPlurals и QuizCubit)', () {
    test('RussianPlurals корректно склоняет слова и дни', () {
      expect(RussianPlurals.wordsWithCount(0), '0 слов');
      expect(RussianPlurals.wordsWithCount(1), '1 слово');
      expect(RussianPlurals.wordsWithCount(2), '2 слова');
      expect(RussianPlurals.wordsWithCount(5), '5 слов');
      expect(RussianPlurals.wordsWithCount(11), '11 слов');
      expect(RussianPlurals.wordsWithCount(21), '21 слово');
      expect(RussianPlurals.daysWithCount(1), '1 день');
      expect(RussianPlurals.daysWithCount(3), '3 дня');
      expect(RussianPlurals.daysWithCount(5), '5 дней');
    });

    test('QuizCubit эмитит QuizEmpty если нет слов для повторения', () async {
      final cubit = QuizCubit(
        _FakeWordsRepository(const [
          Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
        ]),
        _FakeProgressRepository(),
        _FakeAuthRepository(),
      );

      await cubit.startQuiz();
      expect(cubit.state, const QuizEmpty());
      await cubit.close();
    });

    test('QuizCubit генерирует 4 уникальных варианта с добором и обновляет SRS', () async {
      const words = [
        Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
        Word(id: 2, en: 'book', ru: 'книга', level: 'a1'),
        Word(id: 3, en: 'journey', ru: 'путешествие', level: 'b1'),
        Word(id: 4, en: 'knowledge', ru: 'знание', level: 'b2'),
        Word(id: 5, en: 'freedom', ru: 'свобода', level: 'b1'),
      ];

      final pastDate = DateTime.now().subtract(const Duration(hours: 2));
      final progressRepo = _FakeProgressRepository(
        progressMap: {
          1: const WordProgress(wordId: 1, status: WordStatus.learning),
          2: WordProgress(
            wordId: 2,
            status: WordStatus.review,
            consecutiveCorrect: 1,
            totalCorrect: 1,
            nextReview: pastDate,
          ),
        },
        stats: UserStats(lastStudyDate: DateTime.now()),
      );

      final cubit = QuizCubit(
        _FakeWordsRepository(words),
        progressRepo,
        _FakeAuthRepository(),
        Random(42),
      );

      await cubit.startQuiz();
      expect(cubit.state, isA<QuizLoaded>());

      var loaded = cubit.state as QuizLoaded;
      expect(loaded.questions.length, 2);
      for (final q in loaded.questions) {
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.options[q.correctIndex], q.correctAnswer);
      }

      // Первый вопрос: отвечаем правильно
      final firstQuestion = loaded.currentQuestion;
      cubit.selectAnswer(firstQuestion.correctIndex);
      loaded = cubit.state as QuizLoaded;
      expect(loaded.isAnswered, isTrue);
      expect(loaded.correctCount, 1);
      expect(
        progressRepo.progressMap[firstQuestion.word.id]?.status,
        WordStatus.review,
      );

      cubit.nextQuestion();
      loaded = cubit.state as QuizLoaded;
      expect(loaded.currentIndex, 1);
      expect(loaded.isAnswered, isFalse);

      // Второй вопрос: отвечаем неправильно
      final secondQuestion = loaded.currentQuestion;
      final wrongIndex = (secondQuestion.correctIndex + 1) % 4;
      cubit.selectAnswer(wrongIndex);
      loaded = cubit.state as QuizLoaded;
      expect(loaded.wrongCount, 1);
      expect(
        progressRepo.progressMap[secondQuestion.word.id]?.status,
        WordStatus.learning,
      );
      expect(
        progressRepo.progressMap[secondQuestion.word.id]?.consecutiveCorrect,
        0,
      );

      cubit.nextQuestion();
      expect(cubit.state, isA<QuizFinished>());
      final finished = cubit.state as QuizFinished;
      expect(finished.correctCount, 1);
      expect(finished.wrongCount, 1);
      expect(finished.accuracyPercent, 50);
      expect(finished.wrongWords, [secondQuestion.word]);
      expect(progressRepo.stats.todayReviews, 2);
      expect(progressRepo.stats.totalQuizCorrect, 1);
      expect(progressRepo.stats.totalQuizWrong, 1);

      await cubit.close();
    });
  });

  group('Фаза 3 (Левенштейн, WritingCubit и SessionResult)', () {
    test('levenshteinDistance и isAnswerAccepted допускают не более 1 опечатки', () {
      expect(levenshteinDistance('apple', 'apple'), 0);
      expect(levenshteinDistance('  Apple ', 'apple'), 0);
      expect(levenshteinDistance('aple', 'apple'), 1);
      expect(levenshteinDistance('applle', 'apple'), 1);
      expect(levenshteinDistance('apx', 'apple'), 3);

      expect(isAnswerAccepted('', 'apple'), isFalse);
      expect(isAnswerAccepted('   ', 'apple'), isFalse);
      expect(isAnswerAccepted('aple', 'apple'), isTrue);
      expect(isAnswerAccepted('Apple', 'apple'), isTrue);
      expect(isAnswerAccepted('apl', 'apple'), isFalse);
      // Для сверхкоротких слов (<= 2 букв) опечатки не допускаются
      expect(isAnswerAccepted('to', 'go'), isFalse);
      expect(isAnswerAccepted('go', 'go'), isTrue);
    });

    test('WritingCubit принимает опечатку <= 1, обрабатывает skipWord и завершает сессию', () async {
      const words = [
        Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
        Word(id: 2, en: 'book', ru: 'книга', level: 'a1'),
        Word(id: 3, en: 'journey', ru: 'путешествие', level: 'b1'),
      ];

      final progressRepo = _FakeProgressRepository(
        progressMap: {
          1: const WordProgress(wordId: 1, status: WordStatus.learning),
          2: const WordProgress(wordId: 2, status: WordStatus.learning),
          3: const WordProgress(wordId: 3, status: WordStatus.learning),
        },
        stats: UserStats(lastStudyDate: DateTime.now()),
      );

      final cubit = WritingCubit(
        _FakeWordsRepository(words),
        progressRepo,
        _FakeAuthRepository(),
        Random(7),
      );

      await cubit.startSession();
      expect(cubit.state, isA<WritingLoaded>());

      var loaded = cubit.state as WritingLoaded;
      final firstWord = loaded.currentWord;

      // Опечатка длиной 1 символ (пропуск последнего символа) должна засчитаться
      final typoInput =
          firstWord.en.substring(0, firstWord.en.length - 1);
      cubit.checkAnswer(typoInput);
      loaded = cubit.state as WritingLoaded;
      expect(loaded.answerStatus, WritingAnswerStatus.correct);
      expect(loaded.correctCount, 1);

      cubit.nextWord();
      loaded = cubit.state as WritingLoaded;
      final secondWord = loaded.currentWord;

      // Кнопка «Не помню» -> wrong
      cubit.skipWord();
      loaded = cubit.state as WritingLoaded;
      expect(loaded.answerStatus, WritingAnswerStatus.wrong);
      expect(loaded.wrongCount, 1);
      expect(loaded.wrongWords, [secondWord]);

      cubit.nextWord();
      loaded = cubit.state as WritingLoaded;
      final thirdWord = loaded.currentWord;

      // Грубая ошибка (> 1 опечатки) -> wrong
      cubit.checkAnswer('zzzzzzzz');
      loaded = cubit.state as WritingLoaded;
      expect(loaded.answerStatus, WritingAnswerStatus.wrong);
      expect(loaded.wrongCount, 2);
      expect(loaded.wrongWords, [secondWord, thirdWord]);

      cubit.nextWord();
      expect(cubit.state, isA<WritingFinished>());
      final finished = cubit.state as WritingFinished;
      expect(finished.correctCount, 1);
      expect(finished.wrongCount, 2);
      expect(finished.wrongWords, [secondWord, thirdWord]);

      final result = SessionResult(
        correctCount: finished.correctCount,
        wrongCount: finished.wrongCount,
        wrongWords: finished.wrongWords,
        retryRoute: '/learning/writing',
      );
      expect(result.totalCount, 3);
      expect(result.accuracyPercent, 33);

      await cubit.close();
    });
  });

  group('Фаза 3 (SyncService, NotificationService и миграция Firestore)', () {
    test('SyncService.resolveConflict выбирает запись с более поздним lastReviewed', () {
      final earlier = DateTime(2026, 11, 17, 10, 0);
      final later = DateTime(2026, 11, 17, 12, 0);

      final localOlder = WordProgress(
        wordId: 1,
        status: WordStatus.learning,
        lastReviewed: earlier,
        isSynced: false,
      );
      final remoteNewer = WordProgress(
        wordId: 1,
        status: WordStatus.review,
        consecutiveCorrect: 1,
        lastReviewed: later,
        isSynced: false,
      );

      final resolvedRemote = SyncService.resolveConflict(localOlder, remoteNewer);
      expect(resolvedRemote.status, WordStatus.review);
      expect(resolvedRemote.isSynced, isTrue);

      final localNewer = WordProgress(
        wordId: 2,
        status: WordStatus.mastered,
        lastReviewed: later,
        isSynced: false,
      );
      final remoteOlder = WordProgress(
        wordId: 2,
        status: WordStatus.learning,
        lastReviewed: earlier,
        isSynced: true,
      );

      final resolvedLocal = SyncService.resolveConflict(localNewer, remoteOlder);
      expect(resolvedLocal.status, WordStatus.mastered);
      expect(resolvedLocal, localNewer);
    });

    test('FirestoreProgressSource.parseLegacyDocument конвертирует старый формат в WordProgress', () {
      final now = DateTime(2026, 11, 17, 18, 0);
      final legacyData = {
        'learnedWords': [1, 2],
        'learningWords': [2, 3],
        'updatedAt': DateTime(2026, 11, 16, 9, 0),
      };

      final migrated = FirestoreProgressSource.parseLegacyDocument(
        legacyData,
        existing: const {
          1: WordProgress(wordId: 1, status: WordStatus.mastered),
        },
        now: now,
      );

      // Слово 1 уже есть в existing -> пропускается
      expect(migrated.containsKey(1), isFalse);
      // Слово 2 есть в обоих списках -> приоритет у learnedWords (mastered)
      expect(migrated[2]?.status, WordStatus.mastered);
      expect(migrated[2]?.consecutiveCorrect, 5);
      expect(migrated[2]?.isSynced, isTrue);
      // Слово 3 -> learning
      expect(migrated[3]?.status, WordStatus.learning);
      expect(migrated[3]?.nextReview, now);

      // Повторная миграция при migratedToV2 == true не должна выполняться
      final alreadyMigrated = FirestoreProgressSource.parseLegacyDocument({
        ...legacyData,
        'migratedToV2': true,
      });
      expect(alreadyMigrated, isEmpty);
    });

    test('NotificationService.nextScheduledDateTime переносит прошедшее время на завтра', () {
      final now = DateTime(2026, 11, 17, 20, 0);

      final laterToday = NotificationService.nextScheduledDateTime(
        const TimeOfDay(hour: 21, minute: 30),
        now,
      );
      expect(laterToday, DateTime(2026, 11, 17, 21, 30));

      final tomorrow = NotificationService.nextScheduledDateTime(
        const TimeOfDay(hour: 19, minute: 0),
        now,
      );
      expect(tomorrow, DateTime(2026, 11, 18, 19, 0));
    });
  });

  group('Тестовый день', () {
    const uid = 'user_1';
    final auth = _FakeAuthRepository(currentUid: uid);
    final settings = _FakeSettingsRepository(
      const UserSettings(dailyNewWordsGoal: 5),
    );
    final words = _FakeWordsRepository(const [
      Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
      Word(id: 2, en: 'book', ru: 'книга', level: 'a1'),
      Word(id: 3, en: 'snow', ru: 'снег', level: 'a1'),
      Word(id: 4, en: 'home', ru: 'дом', level: 'a1'),
    ]);
    late _FakeProgressRepository real;
    late TestDayRepository progress;

    setUp(() {
      final now = DateTime.now();
      real = _FakeProgressRepository(
        stats: UserStats(
          lastStudyDate: now,
          todayNewWords: 5,
          todayReviews: 3,
          currentStreak: 4,
          longestStreak: 4,
        ),
        progressMap: {
          1: WordProgress(
            wordId: 1,
            status: WordStatus.review,
            totalCorrect: 1,
            nextReview: const StudyDay(1).shift(now),
          ),
        },
      );
      progress = TestDayRepository(real);
    });

    test('Переключение сохраняет время при смене месяца и года', () {
      expect(
        const StudyDay(1).shift(DateTime(2026, 12, 31, 15, 42)),
        DateTime(2027, 1, 1, 15, 42),
      );
      expect(
        const StudyDay(2).shift(DateTime(2028, 2, 28)),
        DateTime(2028, 3, 1),
      );
    });

    test('Свайпы, квиз, написание и серия работают только на копии', () async {
      final before = Map.of(real.progressMap);
      final stats = real.stats;
      final swipe = SwipeCubit(words, progress, settings, auth);
      final quiz = QuizCubit(words, progress, auth);
      final writing = WritingCubit(words, progress, auth);
      addTearDown(swipe.close);
      addTearDown(quiz.close);
      addTearDown(writing.close);

      progress.advance(uid);
      expect(progress.getLocalStats(uid).todayReviews, 0);
      expect(progress.getLocalStats(uid).currentStreak, 4);
      expect(await progress.getWordsDueForReview(uid), [1]);
      await quiz.startQuiz();
      final question = (quiz.state as QuizLoaded).currentQuestion;
      quiz.selectAnswer((question.correctIndex + 1) % 4);
      expect(await progress.getWordsDueForReview(uid), isEmpty);
      expect(progress.getLocalStats(uid).currentStreak, 5);
      final reviewed = progress.getLocalProgress(uid)[1]!;
      expect(
        SrsEngine.isSameDay(reviewed.lastReviewed!, progress.studyDay.now()),
        isTrue,
      );
      expect(
        reviewed.nextReview,
        reviewed.lastReviewed!.add(const Duration(days: 1)),
      );

      progress.advance(uid);
      await writing.startSession();
      expect((writing.state as WritingLoaded).currentWord.id, 1);
      writing.checkAnswer('apple');
      await swipe.loadWords();
      swipe.notKnowWord();
      final copy = progress.getLocalStats(uid);
      expect(copy.currentStreak, 6);
      expect(copy.todayReviews, 1);
      expect(copy.todayNewWords, 1);
      expect(
        progress.getLocalProgress(uid)[2]!.firstSeen!.day,
        progress.studyDay.now().day,
      );
      expect(
        progress.getLocalProgress(uid)[1]!.nextReview,
        progress
            .getLocalProgress(uid)[1]!
            .lastReviewed!
            .add(const Duration(days: 2)),
      );
      expect(() => progress.getLocalProgress('other'), throwsStateError);
      progress.advance(uid);
      progress.advance(uid);
      await swipe.loadWords();
      swipe.knowWord();
      expect(progress.getLocalStats(uid).currentStreak, 1);
      expect(real.loadAllCalls, 0);
      expect(real.stats, stats);
      expect(real.progressMap, before);
      progress.reset();
      expect(progress.getLocalStats(uid), stats);
      expect(progress.getLocalProgress(uid), before);
      await progress.updateStats(uid, stats.copyWith(todayReviews: 4));
      expect(real.stats.todayReviews, 4);
    });

    test(
      'Копия изолирована от облака, сброс показывает актуальные данные',
      () async {
        final events = <String>[];
        final subscription = progress.cloudUpdates.listen(events.add);
        addTearDown(subscription.cancel);
        progress.advance(uid);
        final schedule = ReviewScheduleCubit(words, progress, auth);
        addTearDown(schedule.close);
        expect(schedule.state.remaining, 1);
        real.progressMap.clear();
        real.emitCloudUpdate(uid);
        await Future<void>.delayed(Duration.zero);
        expect(events, isEmpty);
        expect(progress.getLocalProgress(uid).keys, [1]);
        progress.reset();
        real.emitCloudUpdate(uid);
        await Future<void>.delayed(Duration.zero);
        expect(events, [uid]);
        expect(schedule.state.remaining, 0);
        expect(progress.getLocalProgress(uid), isEmpty);
      },
    );

    testWidgets(
      'Настройки обновляют лимит и повторения, сброс и выход возвращают сегодня',
      (tester) async {
        addTearDown(() => sl.reset());
        await tester.binding.setSurfaceSize(const Size(400, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        sl.registerFactory(() => AuthCubit(auth));
        settings.plans[auth.currentUid!] = const CardPlan.beginner();
        sl.registerSingleton<SettingsRepository>(settings);
        sl.registerFactory(() => StudyDayCubit(progress, auth));
        sl.registerFactory(() => ProfileCubit(progress, auth, settings));
        sl.registerFactory(() => DictionaryCubit(words, progress, auth));
        sl.registerFactory(() => SwipeCubit(words, progress, settings, auth));
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        final home = tester.element(find.text('Начать обучение'));
        final dictionary = home.read<DictionaryCubit>();
        final swipe = home.read<SwipeCubit>();
        final router = GoRouter.of(home);
        router.go('/profile');
        await tester.pumpAndSettle();
        Future<void> tap(String label) async {
          final target = find.text(label).last;
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tap('Настройки');
        await tap('Следующий день');
        expect(find.textContaining('(+1 день)'), findsOneWidget);
        expect((dictionary.state as DictionaryLoaded).dueForReviewCount, 1);
        expect((swipe.state as SwipeLoaded).learnedCount, 0);
        expect(find.textContaining('К повторению: 1'), findsOneWidget);
        await tap('На главную');
        expect(find.text('Начать обучение'), findsOneWidget);
        expect(find.textContaining('(+1 день)'), findsOneWidget);
        router.go('/profile');
        await tester.pumpAndSettle();
        await tap('Настройки');
        swipe.notKnowWord();
        await tap('Следующий день');
        expect(find.textContaining('(+2 дня)'), findsOneWidget);
        expect((dictionary.state as DictionaryLoaded).dueForReviewCount, 2);
        await tap('Вернуть реальную дату');
        expect(find.textContaining('Тест •'), findsNothing);
        expect((dictionary.state as DictionaryLoaded).dueForReviewCount, 0);
        expect(swipe.state, isA<SwipeFinished>());
        expect(real.stats.todayNewWords, 5);
        expect(real.progressMap.keys, [1]);
        await tap('Следующий день');
        router.pop();
        await tester.pumpAndSettle();
        expect(find.textContaining('(+1 день)'), findsOneWidget);
        await tap('Выйти');
        expect(progress.studyDay.isTesting, isFalse);
        expect(find.textContaining('Тест •'), findsNothing);
      },
    );
  });

  group('Итоги повторения', () {
    final words = _FakeWordsRepository(
      List.generate(
        15,
        (id) => Word(id: id, en: 'word$id', ru: 'слово$id', level: 'a1'),
      ),
    );

    test('Расписание учитывает только активные слова из словаря', () {
      final now = DateTime(2026, 12, 25, 15);
      final next = now.add(const Duration(days: 1));
      final schedule = ReviewSchedule.calculate(words.words, {
        0: WordProgress(
          wordId: 0,
          status: WordStatus.learning,
          nextReview: next,
        ),
        1: WordProgress(wordId: 1, status: WordStatus.review, nextReview: now),
        2: WordProgress(
          wordId: 2,
          status: WordStatus.review,
          nextReview: next.add(const Duration(days: 1)),
        ),
        3: WordProgress(
          wordId: 3,
          status: WordStatus.learning,
          totalWrong: 1,
          nextReview: next,
        ),
        4: WordProgress(
          wordId: 4,
          status: WordStatus.mastered,
          nextReview: now,
        ),
        50: WordProgress(
          wordId: 50,
          status: WordStatus.review,
          nextReview: now,
        ),
      }, now);
      expect(schedule.remaining, 2);
      expect(schedule.nextReview, next);
    });

    for (final mode in ['Квиз', 'Написание']) {
      testWidgets('$mode — тренировка ошибок и продолжение оставшихся 5 слов', (
        tester,
      ) async {
        addTearDown(() => sl.reset());
        await tester.binding.setSurfaceSize(const Size(400, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final auth = _FakeAuthRepository();
        final progress = _FakeProgressRepository(
          progressMap: {
            for (final word in words.words)
              word.id: WordProgress(
                wordId: word.id,
                status: WordStatus.learning,
              ),
          },
        );
        final settings = _FakeSettingsRepository(const UserSettings());
        sl.registerFactory(() => AuthCubit(auth));
        sl.registerFactory(() => ProfileCubit(progress, auth, settings));
        sl.registerFactory(() => DictionaryCubit(words, progress, auth));
        sl.registerFactory(() => SwipeCubit(words, progress, settings, auth));
        sl.registerFactory(() => ReviewScheduleCubit(words, progress, auth));
        sl.registerFactory(() => QuizCubit(words, progress, auth, Random(42)));
        sl.registerFactory(
          () => WritingCubit(words, progress, auth, Random(42)),
        );

        Future<void> tap(String text) async {
          final target = find.text(text).last;
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        Future<void> answer({bool correct = true}) async {
          if (mode == 'Квиз') {
            final context = tester.element(find.byType(StudyWordCard));
            final state = context.read<QuizCubit>().state as QuizLoaded;
            final question = state.currentQuestion;
            expect(question.options, hasLength(4));
            final index = question.correctIndex + (correct ? 0 : 1);
            await tap(question.options[index % 4]);
          } else if (correct) {
            final input = find.byType(TextField);
            final state =
                tester.element(input).read<WritingCubit>().state
                    as WritingLoaded;
            await tester.enterText(input, state.currentWord.en);
            await tester.pump();
            await tap('Проверить');
          } else {
            await tap('Не помню');
          }
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        await tap('Начать обучение');
        expect(find.text('0 из 15'), findsOneWidget);
        expect(find.text('Осталось 15 слов'), findsOneWidget);
        expect(find.textContaining('(SRS)'), findsNothing);
        await tap(mode);
        for (var i = 0; i < 10; i++) {
          await answer(correct: i >= 2);
        }
        final continueLabel = 'Продолжить ${mode.toLowerCase()} (5 слов)';
        expect(find.text(continueLabel), findsOneWidget);
        expect(find.text('80%'), findsOneWidget);
        final stats = progress.stats;
        final saved = Map.of(progress.progressMap);
        final missed = saved.values
            .where((w) => w.totalWrong > 0)
            .map((w) => w.wordId)
            .toSet();
        expect(missed, hasLength(2));

        await tap('Повторить ошибки (2 слова)');
        expect(find.text('Повтор ошибок 1 из 2'), findsOneWidget);
        for (var i = 0; i < 2; i++) {
          final prompt = tester
              .widget<StudyWordCard>(find.byType(StudyWordCard))
              .prompt;
          final word = words.words.singleWhere(
            (w) => w.en == prompt || w.ru == prompt,
          );
          expect(missed.remove(word.id), isTrue);
          await answer(correct: i == 1);
        }
        await tap('Повторить ошибки (1 слово)');
        await answer();
        expect(find.text('Ошибки исправлены!'), findsOneWidget);
        expect(find.textContaining('Повторить ошибки'), findsNothing);
        expect(progress.stats, stats);
        expect(progress.progressMap, saved);

        await tap(continueLabel);
        expect(
          find.text(mode == 'Квиз' ? 'Вопрос 1 из 5' : 'Слово 1 из 5'),
          findsOneWidget,
        );
        for (var i = 0; i < 5; i++) {
          await answer(correct: mode == 'Квиз' || i > 0);
        }
        expect(progress.stats.todayReviews, 15);
        expect(find.text('Все повторения выполнены!'), findsOneWidget);
        expect(find.textContaining('Следующее повторение'), findsOneWidget);
        expect(find.textContaining('Продолжить'), findsNothing);
        expect(find.text('Ещё раз'), findsNothing);
        if (mode == 'Написание') {
          final finalStats = progress.stats;
          final finalProgress = Map.of(progress.progressMap);
          await tap('Повторить ошибки (1 слово)');
          await answer();
          expect(progress.stats, finalStats);
          expect(progress.progressMap, finalProgress);
          expect(find.text('Все повторения выполнены!'), findsOneWidget);
        }
        expect(find.textContaining('Повторить ошибки'), findsNothing);

        // Синхронизация изменила очередь, пока экран итогов открыт.
        progress.progressMap.clear();
        progress.emitCloudUpdate(auth.currentUid!);
        await tester.pumpAndSettle();
        expect(
          find.text('Новые слова можно добавить в карточках.'),
          findsOneWidget,
        );
        progress.progressMap[0] = const WordProgress(
          wordId: 0,
          status: WordStatus.learning,
        );
        progress.emitCloudUpdate(auth.currentUid!);
        await tester.pumpAndSettle();
        expect(
          find.text('Продолжить ${mode.toLowerCase()} (1 слово)'),
          findsOneWidget,
        );
        await tap('На главную');
        expect(find.text('Начать обучение'), findsOneWidget);
        await tap('Начать обучение');
        expect(find.text('15 из 16'), findsOneWidget);
        expect(find.text('Осталось 1 слово'), findsOneWidget);
        List<double?> reviewBars() => tester
            .widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
            .skip(1)
            .map((bar) => bar.value)
            .toList();
        expect(reviewBars(), [15 / 16]);

        progress.progressMap.clear();
        progress.emitCloudUpdate(auth.currentUid!);
        await tester.pumpAndSettle();
        expect(find.text('Всё повторено!'), findsOneWidget);
        expect(find.text('15 из 15'), findsOneWidget);
        expect(reviewBars(), [1.0]);
      });
    }
  });

  group('Подсказка о перевороте', () {
    final words = _FakeWordsRepository(const [
      Word(id: 1, en: 'book', ru: 'книга', level: 'a1'),
      Word(id: 2, en: 'apple', ru: 'яблоко', level: 'a1'),
    ]);
    late _FakeSettingsRepository settings;
    late TestDayRepository progress;
    late DateTime today;

    setUp(() {
      settings = _FakeSettingsRepository(const UserSettings());
      progress = TestDayRepository(_FakeProgressRepository());
      today = DateTime.now();
    });

    SwipeCubit create(DateTime? created) {
      final cubit = SwipeCubit(
        words,
        progress,
        settings,
        _FakeAuthRepository(currentUserCreatedAt: created),
      );
      addTearDown(cubit.close);
      return cubit;
    }

    test('Только день регистрации и следующий календарный день', () async {
      final yesterday = DateTime(
        today.year,
        today.month,
        today.day - 1,
        23,
        59,
      );
      final second = create(yesterday.toUtc());
      await second.loadWords();
      expect(await second.claimFlipHint(), isTrue);
      expect(await second.claimFlipHint(), isFalse);
      expect(settings.hints, {('user_1', 1)});
      for (final date in [
        null,
        DateTime(today.year, today.month, today.day - 2, 23, 59),
        DateTime(today.year, today.month, today.day + 1),
      ]) {
        final cubit = create(date);
        await cubit.loadWords();
        expect(await cubit.claimFlipHint(), isFalse);
      }
    });

    test('Тестовый день не расходует настоящий показ', () async {
      final cubit = create(today);
      progress.advance('user_1');
      await cubit.loadWords();
      expect(await cubit.claimFlipHint(), isTrue);
      expect(await cubit.claimFlipHint(), isFalse);
      progress.advance('user_1');
      await cubit.loadWords();
      expect(await cubit.claimFlipHint(), isFalse);
      expect(settings.hints, isEmpty);
      progress.reset();
      await cubit.loadWords();
      expect(await cubit.claimFlipHint(), isTrue);
      expect(settings.hints, {('user_1', 0)});
    });

    for (final swipe in [false, true]) {
      testWidgets(
        'Облачко показывается один раз и исчезает при ${swipe ? "свайпе" : "нажатии"}',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(360, 720));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final cubit = create(today);
          final router = GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const SizedBox()),
              GoRoute(path: '/cards', builder: (_, _) => const SwipeScreen()),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            BlocProvider.value(
              value: cubit,
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();
          if (swipe) await cubit.loadWords();
          expect(settings.hints, isEmpty);
          router.push('/cards');
          await tester.pump();
          if (!swipe) {
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.byType(CircularProgressIndicator), findsOneWidget);
            expect(settings.hints, isEmpty);
            await cubit.loadWords();
          }
          await tester.pumpAndSettle();
          final hint = find.textContaining('Нажмите на карточку');
          expect(hint, findsOneWidget);
          expect(settings.hints, {('user_1', 0)});
          if (swipe) {
            await tester.drag(find.text('book'), const Offset(-240, 0));
            await tester.pumpAndSettle();
            expect((cubit.state as SwipeLoaded).currentIndex, 1);
          } else {
            await tester.tapAt(tester.getCenter(hint));
            await tester.pumpAndSettle();
            expect(find.text('книга'), findsOneWidget);
            await tester.tap(find.text('книга'));
            await tester.pumpAndSettle();
            expect(find.text('book'), findsOneWidget);
          }
          expect(hint, findsNothing);
          router.pop();
          await tester.pumpAndSettle();
          await cubit.loadWords();
          router.push('/cards');
          await tester.pumpAndSettle();
          expect(hint, findsNothing);
        },
      );
    }
  });

  group('Вкладки словаря', () {
    Future<void> openDictionary(WidgetTester tester) async {
      addTearDown(() => sl.reset());
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final words = _FakeWordsRepository([
        for (var i = 0; i < 494; i++)
          Word(id: i, en: 'word$i', ru: 'слово$i', level: 'a1'),
        const Word(id: 500, en: 'soup', ru: 'суп', level: 'b1', topic: 'food'),
      ]);
      final auth = _FakeAuthRepository();
      final progress = _FakeProgressRepository(
        progressMap: {
          0: const WordProgress(wordId: 0, status: WordStatus.review),
          for (var i = 1; i < 23; i++)
            i: WordProgress(wordId: i, status: WordStatus.learning),
          23: const WordProgress(wordId: 23, status: WordStatus.mastered),
        },
      );
      final settings = _FakeSettingsRepository(const UserSettings());
      sl.registerFactory(() => AuthCubit(auth));
      sl.registerFactory(() => ProfileCubit(progress, auth, settings));
      sl.registerFactory(() => DictionaryCubit(words, progress, auth));
      sl.registerFactory(() => SwipeCubit(words, progress, settings, auth));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      GoRouter.of(
        tester.element(find.text('Начать обучение')),
      ).go('/dictionary');
      await tester.pumpAndSettle();
    }

    testWidgets('A1 строит только видимые карточки и сохраняет прокрутку', (
      tester,
    ) async {
      await openDictionary(tester);
      await tester.tap(find.text('A1'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 494'), findsOneWidget);
      expect(find.text('23'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('470'), findsOneWidget);
      expect(find.text('word0'), findsOneWidget);
      final tabs = ['На изучении', 'Знаю', 'Новые'];
      final x = tabs
          .map((label) => tester.getCenter(find.text(label)).dx)
          .toList();
      expect(x[0], lessThan(x[1]));
      expect(x[1], lessThan(x[2]));

      await tester.drag(find.byType(TabBarView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.text('word23'), findsOneWidget);
      await tester.tap(find.text('Новые'));
      await tester.pumpAndSettle();
      expect(find.text('word24'), findsOneWidget);
      expect(
        find.byType(WordCard, skipOffstage: false).evaluate().length,
        lessThan(40),
      );
      expect(find.text('word493'), findsNothing);
      final top = tester.getTopLeft(find.text('Новые'));
      await tester.drag(find.byType(ListView), const Offset(0, -460));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Новые')), top);
      double offset() => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(0));
      await tester.tap(find.text('На изучении'));
      await tester.pumpAndSettle();
      expect(offset(), 0);
      await tester.tap(find.text('Новые'));
      await tester.pumpAndSettle();
      expect(offset(), closeTo(before, 0.1));

      await tester.enterText(find.byType(TextField), 'СЛОВО23');
      await tester.pumpAndSettle();
      expect(find.text('word230'), findsOneWidget);
      expect(find.text('1 / 494'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'WoRd0');
      await tester.pumpAndSettle();
      expect(find.text('word0'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'soup');
      await tester.pumpAndSettle();
      expect(find.text('Ничего не найдено'), findsOneWidget);
      await tester.tap(find.byTooltip('Очистить поиск'));
      await tester.pumpAndSettle();
      expect(find.text('470'), findsOneWidget);
    });

    testWidgets(
      'Тема без прогресса открывает новые слова и допускает пустые вкладки',
      (tester) async {
        await openDictionary(tester);
        await tester.tap(find.text('По темам'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Еда'));
        await tester.pumpAndSettle();
        expect(find.text('0 / 1'), findsOneWidget);
        expect(find.text('soup'), findsOneWidget);
        expect(find.text('word24'), findsNothing);
        await tester.tap(find.text('На изучении'));
        await tester.pumpAndSettle();
        expect(find.text('Список пуст'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'суп');
        await tester.pumpAndSettle();
        expect(find.text('soup'), findsOneWidget);
      },
    );
  });

  group('Стартовый уровень карточек', () {
    final words = _FakeWordsRepository(
      (jsonDecode(File('assets/words.json').readAsStringSync()) as List)
          .map((raw) => Word.fromJson(raw))
          .toList(),
    );
    late _FakeProgressRepository progress;
    late _FakeSettingsRepository settings;
    final auth = _FakeAuthRepository();
    final uid = auth.currentUid!;

    setUp(() {
      progress = _FakeProgressRepository();
      settings = _FakeSettingsRepository(const UserSettings());
      sl.registerSingleton<SettingsRepository>(settings);
      sl.registerFactory(() => AuthCubit(auth));
      sl.registerFactory(() => ProfileCubit(progress, auth, settings));
      sl.registerFactory(() => DictionaryCubit(words, progress, auth, settings));
      sl.registerFactory(() => SwipeCubit(words, progress, settings, auth));
      sl.registerFactory(
        () => PlacementCubit(words, settings, progress, auth, Random(5)),
      );
    });
    tearDown(() => sl.reset());

    Future<void> tap(WidgetTester tester, String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    testWidgets('После регистрации открывается выбор уровня до главной', (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final session = tester.element(find.text('Я новичок')).read<AuthCubit>();
      await session.signOut();
      await tester.pumpAndSettle();
      await tap(tester, 'Зарегистрируйтесь');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Алексей');
      await tester.enterText(fields.at(1), 'alex@example.com');
      await tester.enterText(fields.at(2), 'test12345');
      await tap(tester, 'Зарегистрироваться');
      expect(find.text('С чего начнём?'), findsOneWidget);
      expect(find.text('Начать обучение'), findsNothing);
      await tap(tester, 'Я новичок');
      expect(find.text('Начать обучение'), findsOneWidget);
      expect(GoRouter.of(tester.element(find.text('Начать обучение'))).canPop(), isFalse);
    });

    test('Ошибки на пройденной ступени возвращаются в начало очереди', () async {
      final cubit = sl<PlacementCubit>();
      addTearDown(cubit.close);
      await cubit.start();
      final gap = (cubit.state as PlacementAsking).question.word;
      cubit.next(unknown: true);
      for (var i = 0; i < 5; i++) {
        final question = (cubit.state as PlacementAsking).question;
        cubit.select(question.answer);
        cubit.next();
      }
      for (var i = 0; i < 4; i++) {
        cubit.next(unknown: true);
      }
      final result = cubit.state as PlacementResult;
      expect(result.recommended, 'a2');
      expect(result.skipped, 493);
      expect(result.gaps, 5);
      await cubit.save();
      final swipe = sl<SwipeCubit>();
      addTearDown(swipe.close);
      await swipe.loadWords();
      final loaded = swipe.state as SwipeLoaded;
      expect(loaded.checkIds, hasLength(2));
      final deck = loaded.words.where((w) => !loaded.checkIds.contains(w.id)).toList();
      expect(deck.first, gap);
      expect(deck.where((w) => w.level == 'a1'), hasLength(1));
      expect(progress.progressMap, isEmpty);
      expect(progress.stats, UserStats.empty());
    });

    test('Две проверки за день, перезапуск, новый тестовый день и возврат', () async {
      settings.plans[uid] = CardPlan('b1');
      final simulation = TestDayRepository(progress);
      final swipe = SwipeCubit(words, simulation, settings, auth);
      addTearDown(swipe.close);
      SwipeLoaded loaded() => swipe.state as SwipeLoaded;
      int nextCheck() {
        while (!loaded().isCheck) {
          swipe.notKnowWord();
        }
        return loaded().words[loaded().currentIndex].id;
      }

      await swipe.loadWords();
      final ids = loaded().checkIds;
      expect(ids, hasLength(2));
      final first = nextCheck();
      final before = progress.stats.todayNewWords;
      swipe.notKnowWord();
      expect(progress.stats.todayChecks, 1);
      expect(progress.stats.todayNewWords, before);
      expect(progress.progressMap[first]?.status, WordStatus.learning);
      expect(ProgressRepositoryImpl.isWordDueForReview(progress.progressMap[first]!), isTrue);
      settings.plans[uid] = settings.plans[uid]!.withOptions(autoChecks: false);
      await swipe.refreshWords();
      expect(loaded().checkIds, isEmpty);
      settings.plans[uid] = settings.plans[uid]!.withOptions(autoChecks: true);
      await swipe.refreshWords();
      expect(loaded().checkIds, ids.difference({first}));
      final second = nextCheck();
      final beforeSecond = progress.stats.todayNewWords;
      swipe.knowWord();
      expect(progress.stats.todayNewWords, beforeSecond);
      expect(progress.stats.todayChecks, 2);
      expect(progress.stats.totalWordsLearned, 1);
      expect(progress.progressMap[second]?.status, WordStatus.mastered);
      await swipe.refreshWords();
      expect(loaded().checkIds, isEmpty);
      while (swipe.state is SwipeLoaded) {
        swipe.notKnowWord();
      }
      expect((swipe.state as SwipeFinished).learnedCount, 5);
      expect(progress.stats.todayNewWords, 5);
      final original = progress.stats;
      simulation.advance(uid);
      await swipe.refreshWords();
      expect(loaded().checkIds, hasLength(2));
      expect(loaded().checkIds.intersection(ids), isEmpty);
      final simulatedWord = nextCheck();
      swipe.knowWord();
      expect(simulation.getLocalStats(uid).todayChecks, 1);
      simulation.reset();
      expect(simulation.getLocalStats(uid), original);
      expect(progress.progressMap[simulatedWord], isNull);
    });

    test('Смена уровня сохраняет подтверждённые слова и оставляет ошибки в новых', () async {
      settings.plans[uid] = CardPlan('b1', [3]).withOptions(autoChecks: false);
      final dictionary = sl<DictionaryCubit>();
      addTearDown(dictionary.close);
      await dictionary.loadWords();
      dictionary.selectLevel('A1');
      DictionaryLoaded current() => dictionary.state as DictionaryLoaded;
      expect(current().newWordsFiltered.map((w) => w.id), [3]);
      expect(current().familiarWordsFiltered, hasLength(493));
      expect(dictionary.resolveFamiliar(words.words[2], known: true), isFalse);
      expect(dictionary.resolveFamiliar(words.words[0], known: true), isTrue);
      expect(dictionary.resolveFamiliar(words.words[0], known: false), isFalse);
      expect(dictionary.resolveFamiliar(words.words[1], known: false), isTrue);
      expect(current().knownWordsInSelection, 492);
      expect(progress.stats.totalWordsLearned, 1);
      expect(progress.stats.todayChecks, 0);
      final stats = progress.stats;
      settings.plans[uid] = const CardPlan.beginner();
      await dictionary.refreshWords();
      expect(current().masteredWordsFiltered.single.id, 1);
      expect(current().learningWordsFiltered.single.id, 2);
      expect(current().familiarWordsFiltered, isEmpty);
      expect(current().newWordsFiltered, hasLength(492));
      expect(progress.stats, stats);
    });

    testWidgets('В колоде осталось одно проверочное слово', (tester) async {
      settings.plans[uid] = CardPlan('b1');
      final limited = _FakeWordsRepository([words.words.first]);
      final swipe = SwipeCubit(limited, progress, settings, auth);
      addTearDown(swipe.close);
      await swipe.loadWords();
      expect((swipe.state as SwipeLoaded).isCheck, isTrue);
      await tester.pumpWidget(BlocProvider.value(
        value: swipe,
        child: MaterialApp.router(routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const SwipeScreen()),
            GoRoute(path: '/learning/result', builder: (_, state) =>
                SwipeResultScreen(result: state.extra as SwipeFinished)),
          ],
        )),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Знаете это слово?'), findsOneWidget);
      expect(find.text('Проверка · A1'), findsOneWidget);
      await tester.tap(find.text('Учу'));
      await tester.pumpAndSettle();
      expect(find.text('Из них проверочных — 1'), findsOneWidget);
      expect(progress.stats.todayChecks, 1);
      expect(progress.stats.todayNewWords, 0);
      await swipe.refreshWords();
      expect(swipe.state, isA<SwipeEmpty>());
    });

    testWidgets('Словарь, профиль и отключение автопроверки', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      settings.plans[uid] = CardPlan('b1');
      progress.progressMap[1] = const WordProgress(wordId: 1, status: WordStatus.mastered);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final home = tester.element(find.text('Начать обучение'));
      final dictionary = home.read<DictionaryCubit>();
      final swipe = home.read<SwipeCubit>();
      final router = GoRouter.of(home);
      router.go('/dictionary');
      await tester.pumpAndSettle();
      await tap(tester, 'A1');
      expect(find.text('494 / 494'), findsOneWidget);
      expect(find.text('Изучено (1)'), findsOneWidget);
      expect(find.text('Знакомо по тесту (493)'), findsOneWidget);
      await tap(tester, 'book');
      await tap(tester, 'Я знаю это слово');
      expect(progress.progressMap[2]?.status, WordStatus.mastered);
      expect((dictionary.state as DictionaryLoaded).masteredWordsFiltered, hasLength(2));
      await tap(tester, 'cat');
      await tap(tester, 'Добавить в изучение');
      expect(progress.progressMap[3]?.status, WordStatus.learning);
      expect(progress.stats.todayChecks, 0);
      expect(progress.stats.todayNewWords, 0);
      final dict = dictionary.state as DictionaryLoaded;
      expect(dict.dueForReviewCount, 1);
      expect(dict.vocabulary.mastered, 2);
      expect(dict.vocabulary.familiar, 1003);
      expect(dict.countsForTopic('animals').known, dict.countsForTopic('animals').familiar);
      expect(find.text('493 / 494'), findsOneWidget);
      router.go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Оценка · 1005 слов'), findsOneWidget);
      expect(find.text('Знакомо по тесту'), findsOneWidget);
      await tap(tester, 'Настройки');
      await tap(tester, 'Автопроверка');
      expect(settings.cardPlan(uid)?.autoChecks, isFalse);
      expect((swipe.state as SwipeLoaded).checkIds, isEmpty);
      await tap(tester, 'Новые карточки · B1');
      await tap(tester, 'Выбрать уровень');
      await tap(tester, 'A2');
      await tap(tester, 'Выбрать A2');
      expect(settings.cardPlan(uid)?.autoChecks, isFalse);
      expect((swipe.state as SwipeLoaded).checkIds, isEmpty);
      expect((dictionary.state as DictionaryLoaded).familiarLabel, 'Знакомо по уровню');
      expect((dictionary.state as DictionaryLoaded).vocabulary.familiar, 491);
      expect((dictionary.state as DictionaryLoaded).dueForReviewCount, 1);
      await tap(tester, 'Автопроверка');
      expect((swipe.state as SwipeLoaded).checkIds, hasLength(2));
    });

    testWidgets('Новичок начинает с A1 и не видит выбор повторно', (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('С чего начнём?'), findsOneWidget);
      await tap(tester, 'Я новичок');
      expect(settings.cardPlan(uid), const CardPlan.beginner());
      expect(find.text('Начать обучение'), findsOneWidget);
      final home = tester.element(find.text('Начать обучение'));
      expect((home.read<SwipeCubit>().state as SwipeLoaded).checkIds, isEmpty);
      GoRouter.of(home).go('/profile');
      await tester.pumpAndSettle();
      expect(find.text('Изучено'), findsOneWidget);
      expect(find.text('Знакомо по уровню'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Начать обучение'), findsOneWidget);
      expect(find.text('Я новичок'), findsNothing);
    });

    testWidgets('Рекомендация B1, смена уровня и отмена повторного теста', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      progress.progressMap[1] = const WordProgress(wordId: 1, status: WordStatus.learning);
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tap(tester, 'Пройти тест');
      final cubit = tester.element(find.text('Дальше')).read<PlacementCubit>();
      for (var i = 0; i < 8; i++) {
        final q = (cubit.state as PlacementAsking).question;
        await tap(tester, q.options[q.answer]);
        await tap(tester, 'Дальше');
      }
      for (var i = 0; i < 4; i++) {
        await tap(tester, 'Не знаю');
      }
      final result = cubit.state as PlacementResult;
      expect(result.recommended, 'b1');
      expect(result.skipped, 494 + 512 - 1);
      expect(settings.cardPlan(uid), isNull);
      await tap(tester, 'Выбрать B1');
      expect(settings.cardPlan(uid)?.level, 'b1');
      final home = tester.element(find.text('Начать обучение'));
      final swipe = home.read<SwipeCubit>();
      final dictionary = home.read<DictionaryCubit>();
      final loaded = swipe.state as SwipeLoaded;
      expect(loaded.checkIds, hasLength(2));
      final deck = loaded.words.where((w) => !loaded.checkIds.contains(w.id)).toList();
      expect(deck.first.level, 'b1');
      expect(deck.any((w) => w.level.startsWith('a')), isFalse);
      final dict = dictionary.state as DictionaryLoaded;
      expect(dict.dueForReviewCount, 1);
      expect(dict.availableCardCount, deck.length);
      expect(dict.unseenWordsCount, words.words.length - 1);
      expect(progress.stats, UserStats.empty());
      expect(progress.progressMap.length, 1);
      final router = GoRouter.of(home);
      router.push('/settings');
      await tester.pumpAndSettle();
      await tap(tester, 'Новые карточки · B1');
      await tap(tester, 'Пройти тест');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(settings.cardPlan(uid)?.level, 'b1');
      await tap(tester, 'Выбрать уровень');
      await tap(tester, 'A1');
      await tap(tester, 'Выбрать A1');
      expect(find.text('Новые карточки · A1'), findsOneWidget);
      expect((swipe.state as SwipeLoaded).words.length, words.words.length - 1);
    });
  });

  group('Главная и режимы обучения', () {
    late _FakeProgressRepository progress;
    late _FakeAuthRepository auth;

    setUp(() {
      auth = _FakeAuthRepository();
      progress = _FakeProgressRepository();
      final words = _FakeWordsRepository(const [
        Word(id: 1, en: 'book', ru: 'книга', level: 'a1'),
      ]);
      sl.registerFactory(() => AuthCubit(auth));
      sl.registerFactory(() => ProfileCubit(progress, auth));
      sl.registerFactory(() => DictionaryCubit(words, progress, auth));
    });
    tearDown(() => sl.reset());

    testWidgets('Новичок видит первый шаг и две группы режимов', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Готовы изучить первые слова?'), findsOneWidget);
      expect(find.textContaining('продолжить'), findsNothing);
      expect(find.textContaining('нажмите «Учу»'), findsOneWidget);
      expect(find.textContaining('повторения выполнены'), findsNothing);
      expect(find.text('0 / 0'), findsNothing);
      expect(find.text('Повторение'), findsOneWidget);
      expect(find.text('Квиз'), findsOneWidget);
      expect(find.text('Написание'), findsOneWidget);

      final start = find.text('Начать обучение');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      expect(top('Новые слова'), lessThan(top('Карточки')));
      expect(top('Карточки'), lessThan(top('Повторение')));
      expect(top('Повторение'), lessThan(top('Квиз')));
      expect(top('Квиз'), lessThan(top('Написание')));
      expect(find.text('Нет повторений'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('Очередь, выполненные повторения и день без заданий', (
      tester,
    ) async {
      final now = DateTime.now();
      progress.progressMap[1] = WordProgress(
        wordId: 1,
        status: WordStatus.learning,
        nextReview: now.add(const Duration(days: 1)),
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.textContaining('Готовы продолжить'), findsOneWidget);
      expect(find.text('Осталось 1 слово'), findsOneWidget);
      expect(find.text('0 / 1'), findsOneWidget);

      progress.progressMap[1] = progress.progressMap[1]!.copyWith(
        status: WordStatus.review,
        totalCorrect: 1,
      );
      progress.stats = UserStats(lastStudyDate: now, todayReviews: 1);
      progress.emitCloudUpdate(auth.currentUid!);
      await tester.pumpAndSettle();
      expect(find.text('На сегодня все повторения выполнены'), findsOneWidget);
      expect(find.text('1 / 1'), findsOneWidget);

      progress.stats = UserStats(
        lastStudyDate: now.subtract(const Duration(days: 1)),
      );
      progress.emitCloudUpdate(auth.currentUid!);
      await tester.pumpAndSettle();
      expect(find.textContaining('Готовы продолжить'), findsOneWidget);
      expect(find.text('Сегодня нет слов для повторения'), findsOneWidget);
      expect(find.textContaining('повторения выполнены'), findsNothing);
      expect(find.text('0 / 0'), findsNothing);
    });
  });

  group('Итоги свайп-карточек', () {
    testWidgets('Обучение показывает остаток до дневной цели и доступные слова', (tester) async {
      addTearDown(() => sl.reset());
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = _FakeAuthRepository();
      final progress = _FakeProgressRepository(
        stats: UserStats(todayNewWords: 9, lastStudyDate: DateTime.now()),
      );
      final settings = _FakeSettingsRepository(
        const UserSettings(dailyNewWordsGoal: 15),
      );
      final words = _FakeWordsRepository(List.generate(
        20,
        (id) => Word(id: id, en: 'word$id', ru: 'слово$id', level: 'a1'),
      ));
      sl.registerFactory(() => AuthCubit(auth));
      sl.registerFactory(() => ProfileCubit(progress, auth, settings));
      sl.registerFactory(() => DictionaryCubit(words, progress, auth));
      sl.registerFactory(() => SwipeCubit(words, progress, settings, auth));

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final start = find.text('Начать обучение');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      double? fraction() => tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      ).value;
      expect(find.text('Нет повторений'), findsOneWidget);
      expect(find.text('0 из 0'), findsNothing);
      expect(find.text('Всё повторено!'), findsNothing);
      expect(find.text('Осталось 6 слов'), findsOneWidget);
      expect(find.text('9 из 15'), findsOneWidget);
      expect(find.textContaining('Доступно новых'), findsNothing);
      expect(fraction(), 0.6);

      final context = tester.element(find.text('Карточки'));
      final profile = context.read<ProfileCubit>();
      final dictionary = context.read<DictionaryCubit>();
      settings.settings = const UserSettings(dailyNewWordsGoal: 10);
      await profile.loadProfile();
      await tester.pumpAndSettle();
      expect(find.text('Осталось 1 слово'), findsOneWidget);
      expect(fraction(), 0.9);

      progress.stats = progress.stats.copyWith(
        lastStudyDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      await profile.loadProfile();
      await tester.pumpAndSettle();
      expect(find.text('Осталось 10 слов'), findsOneWidget);
      expect(fraction(), 0);
      for (var id = 0; id < 18; id++) {
        progress.progressMap[id] = WordProgress(wordId: id, status: WordStatus.mastered);
      }
      await dictionary.refreshWords();
      await tester.pumpAndSettle();
      expect(find.text('Доступно 2 слова'), findsOneWidget);
      for (var id = 18; id < 20; id++) {
        progress.progressMap[id] = WordProgress(wordId: id, status: WordStatus.mastered);
      }
      await dictionary.refreshWords();
      await tester.pumpAndSettle();
      expect(find.text('Нет новых слов'), findsOneWidget);
      expect(find.text('Цель выполнена!'), findsNothing);
    });

    testWidgets('Отделяет дневную цель от счётчиков занятия и возвращает на главную', (tester) async {
      addTearDown(() => sl.reset());
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = _FakeAuthRepository();
      final progress = _FakeProgressRepository(
        stats: UserStats(todayNewWords: 14, lastStudyDate: DateTime.now()),
      );
      final settings = _FakeSettingsRepository(const UserSettings(dailyNewWordsGoal: 15));
      final words = _FakeWordsRepository(const [
        Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
        Word(id: 2, en: 'book', ru: 'книга', level: 'a1'),
        Word(id: 3, en: 'snow', ru: 'снег', level: 'a1'),
        Word(id: 4, en: 'home', ru: 'дом', level: 'a1'),
      ]);
      sl.registerFactory(() => AuthCubit(auth));
      sl.registerFactory(() => ProfileCubit(progress, auth, settings));
      sl.registerFactory(() => DictionaryCubit(words, progress, auth));
      sl.registerFactory(() => SwipeCubit(words, progress, settings, auth));

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        final target = find.text(text).last;
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Начать обучение');
      expect(find.text('Осталось 1 слово'), findsOneWidget);
      expect(find.text('14 из 15'), findsOneWidget);
      await tap('Карточки');
      await tap('Знаю');
      await tap('Знаю');
      await tap('Учу');

      expect(find.byType(SwipeResultScreen), findsOneWidget);
      expect(find.text('Цель выполнена!'), findsOneWidget);
      expect(find.text('15 из 15'), findsOneWidget);
      expect(find.text('За это занятие'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Слова уже можно повторить'), findsOneWidget);
      expect(find.byType(SessionResultScreen), findsNothing);
      expect(find.text('Ещё раз'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      await tap('На главную');
      expect(find.text('15 / 15'), findsOneWidget);
      await tap('Начать обучение');
      expect(find.text('Цель выполнена!'), findsOneWidget);
      expect(find.text('15 из 15'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator).first);
      expect(bar.value, 1);
      await tap('Карточки');
      expect(find.text('Цель выполнена!'), findsOneWidget);
      expect(find.text('За это занятие'), findsNothing);
    });

    testWidgets('Карточки закончились до цели, на повторение ничего не добавлено', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(
        home: SwipeResultScreen(
          result: SwipeFinished(learnedCount: 3, dailyGoal: 5, sessionKnowCount: 2),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Карточки закончились'), findsOneWidget);
      expect(find.text('Цель выполнена!'), findsNothing);
      expect(find.text('Слова уже можно повторить'), findsNothing);
      final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
      expect(bar.value, 0.6);
      expect(find.text('На главную').hitTestable(), findsOneWidget);
    });
  });

  group('Регрессионные тесты исправленных багов', () {
    testWidgets('После успешной регистрации открывается главная', (tester) async {
      addTearDown(() => sl.reset());
      final guest = _FakeAuthRepository(currentUid: null);
      final user = _FakeAuthRepository();
      final progress = _FakeProgressRepository();
      final words = _FakeWordsRepository([]);
      final settings = _FakeSettingsRepository(const UserSettings());
      sl.registerFactory(() => AuthCubit(guest));
      sl.registerFactory(() => ProfileCubit(progress, user));
      sl.registerFactory(() => DictionaryCubit(words, progress, user));
      sl.registerFactory(() => SwipeCubit(words, progress, settings, user));

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Зарегистрируйтесь'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Алексей');
      await tester.enterText(fields.at(1), 'alex@example.com');
      await tester.enterText(fields.at(2), 'sample-password');
      final submit = find.text('Зарегистрироваться');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Здравствуйте, Алексей'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('SwipeScreen не падает если осталось ровно 1 unseen слово', (tester) async {
      final cubit = SwipeCubit(
        _FakeWordsRepository(const [
          Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
        ]),
        _FakeProgressRepository(),
        _FakeSettingsRepository(const UserSettings(dailyNewWordsGoal: 5)),
        _FakeAuthRepository(),
      );
      await cubit.loadWords();
      expect(cubit.state, isA<SwipeLoaded>());

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const SwipeScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<SwipeCubit>.value(
          value: cubit,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();

      expect(find.text('apple'), findsOneWidget);
      await tester.tap(find.text('apple'));
      await tester.pump();
      expect(find.text('яблоко'), findsOneWidget);
      expect(find.text('apple'), findsNothing);
      expect(find.text('Знаю'), findsOneWidget);
      expect(find.text('Учу'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      router.dispose();
      await tester.runAsync(() => cubit.close());
    });

    test('DictionaryCubit применяет отложенный выбор категории при загрузке и обновляется по cloudUpdates', () async {
      final progressRepo = _FakeProgressRepository();
      final cubit = DictionaryCubit(
        _FakeWordsRepository(const [
          Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1', topic: 'food'),
          Word(id: 2, en: 'challenge', ru: 'вызов', level: 'b2', topic: 'work'),
        ]),
        progressRepo,
        _FakeAuthRepository(),
      );

      // Выбор уровня до завершения loadWords() не должен теряться
      cubit.selectCategory('a1');
      await cubit.loadWords();

      expect(cubit.state, isA<DictionaryLoaded>());
      var loaded = cubit.state as DictionaryLoaded;
      expect(loaded.selectedLevel, 'A1');
      expect(loaded.newWordsFiltered.map((w) => w.id), [1]);

      // Фоновое обновление из облака обновляет UI без повторного вызова loadAllProgress
      final callsBefore = progressRepo.loadAllCalls;
      progressRepo.progressMap[1] = const WordProgress(
        wordId: 1,
        status: WordStatus.mastered,
      );
      progressRepo.emitCloudUpdate('user_1');
      await Future<void>.delayed(Duration.zero);

      loaded = cubit.state as DictionaryLoaded;
      expect(loaded.masteredWordsFiltered.map((w) => w.id), [1]);
      expect(progressRepo.loadAllCalls, callsBefore);

      await cubit.close();
    });

    test('WritingCubit игнорирует пустой ввод без штрафа SRS', () async {
      final pastDue = DateTime.now().subtract(const Duration(hours: 1));
      final progressRepo = _FakeProgressRepository(
        progressMap: {
          1: WordProgress(
            wordId: 1,
            status: WordStatus.review,
            consecutiveCorrect: 2,
            nextReview: pastDue,
          ),
        },
        stats: UserStats(lastStudyDate: DateTime.now()),
      );
      final cubit = WritingCubit(
        _FakeWordsRepository(const [
          Word(id: 1, en: 'apple', ru: 'яблоко', level: 'a1'),
        ]),
        progressRepo,
        _FakeAuthRepository(),
      );

      await cubit.startSession();
      cubit.checkAnswer('   ');

      final loaded = cubit.state as WritingLoaded;
      expect(loaded.isAnswered, isFalse);
      expect(loaded.wrongCount, 0);
      expect(progressRepo.progressMap[1]?.consecutiveCorrect, 2);

      await cubit.close();
    });

    test('ProfileCubit автоматически обновляет статистику при cloudUpdates', () async {
      final progressRepo = _FakeProgressRepository(
        stats: const UserStats(currentStreak: 1, totalWordsLearned: 1),
      );
      final cubit = ProfileCubit(progressRepo, _FakeAuthRepository());

      await cubit.loadProfile();
      expect((cubit.state as ProfileLoaded).stats.currentStreak, 1);

      progressRepo.stats = const UserStats(
        currentStreak: 5,
        totalWordsLearned: 10,
      );
      progressRepo.emitCloudUpdate('user_1');
      await Future<void>.delayed(Duration.zero);

      final updated = cubit.state as ProfileLoaded;
      expect(updated.stats.currentStreak, 5);
      expect(updated.stats.totalWordsLearned, 10);

      await cubit.close();
    });

    test('SyncService дедуплицирует параллельные syncAll и сохраняет локальную статистику с isSynced = false', () async {
      final tempDir = await Directory.systemTemp.createTemp('my_english_sync_');
      try {
        Hive.init(tempDir.path);
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(WordProgressAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(UserStatsAdapter());
        }

        final progressBox =
            await Hive.openBox<WordProgress>('sync_test_progress');
        final statsBox = await Hive.openBox<UserStats>('sync_test_stats');
        final localSource = HiveProgressSource(
          progressBox: progressBox,
          statsBox: statsBox,
        );

        final today = DateTime(2026, 11, 18, 12, 0);
        // Оффлайн-обновление с той же датой, но isSynced == false
        await localSource.putStats(
          'u1',
          UserStats(
            currentStreak: 3,
            todayReviews: 5,
            lastStudyDate: today,
            isSynced: false,
          ),
        );

        final remoteFake = _FakeRemoteProgressSource(
          remoteStats: UserStats(
            currentStreak: 2,
            todayReviews: 1,
            lastStudyDate: today,
          ),
        );
        final syncService = SyncService(localSource, remoteFake);

        final futures = await Future.wait([
          syncService.syncAll('u1'),
          syncService.syncAll('u1'),
        ]);

        expect(futures.length, 2);
        // Повторный параллельный syncAll переиспользовал один запрос к Firestore
        expect(remoteFake.fetchProgressCalls, 1);
        expect(remoteFake.savedStats?.todayReviews, 5);
        expect(localSource.getStats('u1').isSynced, isTrue);

        await progressBox.close();
        await statsBox.close();
      } finally {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });

    test('assets/words.json содержит 3000+ уникальных слов, все 6 уровней и исходные id 1..15', () {
      final raw = File('assets/words.json').readAsStringSync();
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => Word.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(list.length, greaterThanOrEqualTo(3000));

      final ids = list.map((w) => w.id).toSet();
      expect(ids.length, list.length);

      final enKeys = list.map((w) => w.en.trim().toLowerCase()).toSet();
      expect(enKeys.length, list.length);

      final levels = list.map((w) => w.level).toSet();
      expect(levels, containsAll(['a1', 'a2', 'b1', 'b2', 'c1', 'c2']));

      expect(list[0].id, 1);
      expect(list[0].en, 'apple');
      expect(list[14].id, 15);
      expect(list[14].en, 'memory');
    });
  });
}

class _FakeRemoteProgressSource extends FirestoreProgressSource {
  int fetchProgressCalls = 0;
  final UserStats? remoteStats;
  UserStats? savedStats;

  _FakeRemoteProgressSource({this.remoteStats});

  @override
  Future<Map<int, WordProgress>> fetchAllProgress(String uid) async {
    fetchProgressCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return {};
  }

  @override
  Future<Map<int, WordProgress>> migrateLegacyFormatIfNeeded(
    String uid, {
    Map<int, WordProgress> existingRemote = const {},
  }) async {
    return {};
  }

  @override
  Future<void> setBatchWordProgress(
    String uid,
    List<WordProgress> items,
  ) async {}

  @override
  Future<UserStats?> fetchStats(String uid) async => remoteStats;

  @override
  Future<void> setStats(String uid, UserStats stats) async {
    savedStats = stats;
  }
}
