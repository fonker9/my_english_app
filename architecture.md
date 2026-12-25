# 📐 My English App — Архитектурный документ

> **Версия:** 1.0  
> **Дата:** 2026-11-16  
> **Назначение:** Этот документ — главный источник истины для разработки. Любой разработчик (или нейросеть) должен опираться на него при реализации.

---

## 1. Обзор продукта

Мобильное приложение для изучения английских слов с тремя режимами обучения, интервальным повторением (SRS), синхронизацией прогресса между устройствами и локальным оффлайн-хранилищем.

**Целевая платформа:** Android (Flutter)  
**Язык интерфейса:** Русский  
**Направление обучения:** Английский → Русский / Русский → Английский(Русский человек будет учить в нем английский)

---

## 2. Принятые решения

| Решение | Выбор | Обоснование |
|---|---|---|
| State management | **Cubit** (flutter_bloc) | Уже используется, подходит по сложности |
| Навигация | **go_router** | Deep links для уведомлений, auth redirect, декларативные маршруты |
| Локальное хранилище | **Hive** | Быстрый, не требует нативных зависимостей, уже в pubspec |
| Облачное хранилище | **Cloud Firestore** | Уже настроен, auth-интеграция из коробки |
| Стратегия синхронизации | **Local-first** | Записываем в Hive сразу → синхронизируем с Firestore фоново |
| DI | **get_it** | Единый сервис-локатор, простой в использовании |
| SRS-алгоритм | **Упрощённый** | Интервалы ×2 (1→2→4→8→16 дней), сброс при ошибке |
| Google Sign-In | **Не сейчас** | Архитектура предусматривает добавление позже |
| База слов | **JSON в assets** | 3000–5000 слов, заполняется с помощью нейросети |

---

## 3. Структура папок

```
lib/
├── main.dart                              # Точка входа: initApp() → runApp()
│
├── app/
│   ├── app.dart                           # MyApp виджет, MultiBlocProvider
│   ├── router.dart                        # GoRouter: маршруты, redirect
│   └── theme/
│       ├── app_colors.dart                # Палитра цветов (#FFFAE9, #A43032, ...)
│       └── app_text_styles.dart           # Стили текста (Prosto One, Days One, SF Pro)
│
├── core/
│   ├── di/
│   │   └── service_locator.dart           # GetIt: регистрация зависимостей
│   ├── srs/
│   │   └── srs_engine.dart                # Алгоритм интервального повторения
│   ├── sync/
│   │   └── sync_service.dart              # Синхронизация Hive ↔ Firestore
│   └── utils/
│       ├── levenshtein.dart               # Расстояние Левенштейна (для режима Написание)
│       └── russian_plurals.dart           # «1 слово / 2 слова / 5 слов»
│
├── data/
│   ├── models/
│   │   ├── word.dart                      # Модель слова (из JSON)
│   │   ├── word_progress.dart             # Прогресс по конкретному слову (SRS)
│   │   ├── user_stats.dart                # Статистика пользователя
│   │   └── user_settings.dart             # Настройки (дневная цель, время уведомлений)
│   ├── repositories/
│   │   ├── words_repository.dart          # Абстрактный + реализация
│   │   ├── progress_repository.dart       # Абстрактный + реализация (Hive + Firestore)
│   │   ├── auth_repository.dart           # Абстрактный + реализация
│   │   └── settings_repository.dart       # Абстрактный + реализация (Hive)
│   └── sources/
│       ├── local/
│       │   ├── hive_progress_source.dart  # CRUD для WordProgress в Hive
│       │   └── hive_settings_source.dart  # CRUD для UserSettings в Hive
│       ├── remote/
│       │   ├── firestore_progress_source.dart  # CRUD для прогресса в Firestore
│       │   └── firebase_auth_source.dart       # Firebase Auth операции
│       └── asset/
│           └── asset_words_source.dart    # Загрузка words.json из assets
│
├── features/
│   ├── auth/
│   │   ├── cubit/
│   │   │   ├── auth_cubit.dart
│   │   │   └── auth_state.dart
│   │   └── ui/
│   │       ├── login_screen.dart
│   │       └── register_screen.dart
│   │
│   ├── home/
│   │   └── ui/
│   │       └── home_screen.dart           # Дашборд: приветствие, streak, цель, кнопки
│   │
│   ├── dictionary/
│   │   ├── cubit/
│   │   │   ├── dictionary_cubit.dart
│   │   │   └── dictionary_state.dart
│   │   └── ui/
│   │       ├── dictionary_main_screen.dart   # Уровни + темы
│   │       └── dictionary_level_screen.dart  # Слова уровня/темы
│   │
│   ├── learning/
│   │   ├── cubit/
│   │   │   ├── swipe_cubit.dart           # Свайп-карточки (существующий, рефакторинг)
│   │   │   ├── swipe_state.dart
│   │   │   ├── quiz_cubit.dart            # НОВЫЙ: квиз (4 варианта)
│   │   │   ├── quiz_state.dart
│   │   │   ├── writing_cubit.dart         # НОВЫЙ: написание слова
│   │   │   └── writing_state.dart
│   │   └── ui/
│   │       ├── learning_hub_screen.dart    # НОВЫЙ: выбор режима обучения
│   │       ├── swipe_screen.dart           # Свайп-карточки (рефакторинг learning_screen)
│   │       ├── quiz_screen.dart            # НОВЫЙ: экран квиза
│   │       ├── writing_screen.dart         # НОВЫЙ: экран написания
│   │       └── session_result_screen.dart  # НОВЫЙ: результаты сессии
│   │
│   ├── profile/
│   │   ├── cubit/
│   │   │   ├── profile_cubit.dart         # НОВЫЙ: загрузка статистики
│   │   │   └── profile_state.dart
│   │   └── ui/
│   │       ├── profile_screen.dart        # Рефакторинг: статистика + выход
│   │       └── settings_screen.dart       # НОВЫЙ: настройки
│   │
│   └── notifications/
│       └── notification_service.dart      # НОВЫЙ: локальные уведомления
│
├── shared/
│   └── widgets/
│       ├── app_button.dart                # Переиспользуемая кнопка
│       ├── word_card.dart                 # Карточка слова (для словаря и обучения)
│       └── progress_bar.dart              # Полоска прогресса
│
└── firebase_options.dart                  # Без изменений
```

---

## 4. Модели данных

### 4.1. Word (из JSON в assets)

```dart
class Word {
  final int id;
  final String en;           // "apple"
  final String ru;           // "яблоко"
  final String level;        // "a1"
  final String topic;        // "food"
  final String partOfSpeech; // "noun"
  final String transcription;// "/ˈæp.əl/"
  final String? example;     // "I eat an apple every day."
  final String? exampleRu;   // "Я ем яблоко каждый день."
}
```

**JSON-файл (`assets/words.json`)** — 3000–5000 записей, сгенерированных нейросетью.

**Уровни:** `a1`, `a2`, `b1`, `b2`, `c1`, `c2`

**Темы (примеры):** `food`, `travel`, `family`, `work`, `nature`, `health`, `technology`, `education`, `shopping`, `emotions`, `home`, `sport`, `transport`, `weather`, `clothes`, `body`, `time`, `city`, `animals`, `hobbies`

### 4.2. WordProgress (Hive + Firestore)

```dart
@HiveType(typeId: 0)
class WordProgress {
  @HiveField(0)
  final int wordId;

  @HiveField(1)
  final WordStatus status;       // unseen, learning, review, mastered

  @HiveField(2)
  final int consecutiveCorrect;  // серия правильных ответов (для SRS)

  @HiveField(3)
  final int totalCorrect;        // всего правильных ответов

  @HiveField(4)
  final int totalWrong;          // всего неправильных ответов

  @HiveField(5)
  final DateTime? lastReviewed;  // когда последний раз повторяли

  @HiveField(6)
  final DateTime? nextReview;    // когда следующее повторение (SRS)

  @HiveField(7)
  final DateTime? firstSeen;     // когда слово впервые увидели

  @HiveField(8)
  final bool isSynced;           // синхронизировано ли с Firestore
}

enum WordStatus { unseen, learning, review, mastered }
```

### 4.3. UserStats (Hive + Firestore)

```dart
@HiveType(typeId: 1)
class UserStats {
  @HiveField(0)
  final int currentStreak;       // текущая серия дней

  @HiveField(1)
  final int longestStreak;       // самая длинная серия

  @HiveField(2)
  final DateTime? lastStudyDate; // дата последнего занятия

  @HiveField(3)
  final int todayNewWords;       // новых слов сегодня

  @HiveField(4)
  final int todayReviews;        // повторений сегодня

  @HiveField(5)
  final int totalWordsLearned;   // всего слов со статусом mastered

  @HiveField(6)
  final int totalQuizCorrect;    // всего правильных в квизе

  @HiveField(7)
  final int totalQuizWrong;      // всего неправильных в квизе
}
```

### 4.4. UserSettings (Hive only)

```dart
@HiveType(typeId: 2)
class UserSettings {
  @HiveField(0)
  final int dailyNewWordsGoal;        // 5, 10, 15 или 20 (по умолчанию 5)

  @HiveField(1)
  final TimeOfDay? notificationTime;  // время уведомления (null = выключено)

  @HiveField(2)
  final bool notificationsEnabled;    // вкл/выкл уведомления
}
```

---

## 5. Слой данных: Data Sources → Repositories

### 5.1. Принцип

```mermaid
flowchart LR
    A["UI (Screens)"] --> B["Cubits"]
    B --> C["Repositories"]
    C --> D["Local Source (Hive)"]
    C --> E["Remote Source (Firestore)"]
    C --> F["Asset Source (JSON)"]
```

**Репозиторий** — единая точка доступа к данным. Внутри решает: откуда читать (Hive/Firestore/assets) и куда писать.

### 5.2. WordsRepository

```dart
abstract class WordsRepository {
  /// Загружает все слова из assets. Кэширует в памяти.
  Future<List<Word>> getAllWords();

  /// Фильтрует слова по уровню и/или теме.
  List<Word> getFilteredWords({String? level, String? topic});

  /// Возвращает список уникальных тем.
  List<String> getAvailableTopics();
}
```

**Реализация:** Загружает `words.json` один раз, кэширует в `List<Word>`. Иммутабельный — не хранит прогресс.

> [!IMPORTANT]
> В отличие от текущей реализации, `WordsRepository` **НЕ** хранит `isLearned`/`isLearning`. Это ответственность `ProgressRepository`. Слова и прогресс — разные сущности.

### 5.3. ProgressRepository

```dart
abstract class ProgressRepository {
  /// Загружает прогресс по всем словам для текущего пользователя.
  Future<Map<int, WordProgress>> loadAllProgress(String uid);

  /// Обновляет прогресс по одному слову.
  Future<void> updateWordProgress(String uid, WordProgress progress);

  /// Загружает статистику пользователя.
  Future<UserStats> loadStats(String uid);

  /// Обновляет статистику.
  Future<void> updateStats(String uid, UserStats stats);

  /// Возвращает слова, которые нужно повторить сегодня (nextReview <= now).
  Future<List<int>> getWordsDueForReview(String uid);

  /// Принудительная синхронизация с Firestore.
  Future<void> syncWithCloud(String uid);
}
```

**Реализация (ProgressRepositoryImpl):**

```
Чтение:  Hive (мгновенно) → UI получает данные
         Firestore (фоново) → если отличается → обновляем Hive → UI обновляется

Запись:  Hive (мгновенно, isSynced = false) → UI обновляется
         Firestore (фоново) → при успехе → isSynced = true
```

### 5.4. AuthRepository

```dart
abstract class AuthRepository {
  Future<String> signIn(String email, String password);
  Future<String> signUp(String email, String password, String nickname);
  Future<void> signOut();
  Stream<String?> authStateChanges(); // uid или null
  String? get currentUid;
  String? get currentDisplayName;
}
```

### 5.5. SettingsRepository

```dart
abstract class SettingsRepository {
  Future<UserSettings> loadSettings();
  Future<void> saveSettings(UserSettings settings);
}
```

**Реализация:** Только Hive (настройки локальные, не синхронизируются).

---

## 6. SRS-алгоритм (Spaced Repetition)

### 6.1. Логика

```dart
class SrsEngine {
  /// Вычисляет следующий интервал повторения.
  ///
  /// [consecutiveCorrect] — серия правильных ответов подряд.
  /// Возвращает количество дней до следующего повторения.
  static int nextIntervalDays(int consecutiveCorrect) {
    // 1 → 2 → 4 → 8 → 16 → mastered
    const intervals = [1, 2, 4, 8, 16];
    if (consecutiveCorrect >= intervals.length) return -1; // mastered
    return intervals[consecutiveCorrect];
  }

  /// Обрабатывает ответ пользователя и возвращает обновлённый прогресс.
  static WordProgress processAnswer({
    required WordProgress current,
    required bool isCorrect,
  }) {
    if (isCorrect) {
      final newConsecutive = current.consecutiveCorrect + 1;
      final intervalDays = nextIntervalDays(newConsecutive);

      return current.copyWith(
        consecutiveCorrect: newConsecutive,
        totalCorrect: current.totalCorrect + 1,
        lastReviewed: DateTime.now(),
        nextReview: intervalDays == -1
            ? null  // mastered — больше не повторять
            : DateTime.now().add(Duration(days: intervalDays)),
        status: intervalDays == -1
            ? WordStatus.mastered
            : WordStatus.review,
        isSynced: false,
      );
    } else {
      return current.copyWith(
        consecutiveCorrect: 0,  // сброс серии
        totalWrong: current.totalWrong + 1,
        lastReviewed: DateTime.now(),
        nextReview: DateTime.now().add(const Duration(days: 1)),
        status: WordStatus.learning,
        isSynced: false,
      );
    }
  }
}
```

### 6.2. Жизненный цикл слова

```mermaid
stateDiagram-v2
    [*] --> unseen: Слово в базе
    unseen --> mastered: Свайп "Знаю"
    unseen --> learning: Свайп "Учу"
    learning --> review: Правильный ответ в квизе/написании
    review --> review: Правильный ответ (интервал x2)
    review --> learning: Неправильный ответ (сброс)
    review --> mastered: 5 правильных подряд (16 дней)
    mastered --> [*]
```

| Статус | Описание | Где появляется |
|---|---|---|
| `unseen` | Слово ещё не встречалось | Свайп-карточки |
| `learning` | Отмечено «Учу» или ошибка при повторении | Словарь: «На изучении» |
| `review` | Ждёт повторения по расписанию SRS | Квиз / Написание |
| `mastered` | 5 правильных ответов подряд | Словарь: «Изучено» |

---

## 7. Навигация (GoRouter)

### 7.1. Карта маршрутов

```dart
final goRouter = GoRouter(
  initialLocation: '/home',
  redirect: (context, state) {
    final isLoggedIn = authCubit.state is AuthSuccess;
    final isAuthRoute = state.matchedLocation == '/login'
        || state.matchedLocation == '/register';

    if (!isLoggedIn && !isAuthRoute) return '/login';
    if (isLoggedIn && isAuthRoute) return '/home';
    return null;
  },
  routes: [
    // --- Auth ---
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),

    // --- Main (Shell with Bottom Nav) ---
    ShellRoute(
      builder: (_, __, child) => MainTabsScreen(child: child),
      routes: [
        GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/dictionary', builder: (_, __) => const DictionaryMainScreen()),
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      ],
    ),

    // --- Dictionary detail ---
    GoRoute(
      path: '/dictionary/:level',
      builder: (_, state) => DictionaryLevelScreen(
        level: state.pathParameters['level']!,
      ),
    ),

    // --- Learning ---
    GoRoute(path: '/learning', builder: (_, __) => const LearningHubScreen()),
    GoRoute(path: '/learning/swipe', builder: (_, __) => const SwipeScreen()),
    GoRoute(path: '/learning/quiz', builder: (_, __) => const QuizScreen()),
    GoRoute(path: '/learning/writing', builder: (_, __) => const WritingScreen()),
    GoRoute(path: '/learning/result', builder: (_, state) =>
      SessionResultScreen(extra: state.extra as SessionResult)),

    // --- Settings ---
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
  ],
);
```

### 7.2. Схема навигации

```mermaid
flowchart TD
    START["Запуск приложения"] --> AUTH_CHECK{"Авторизован?"}
    AUTH_CHECK -->|Нет| LOGIN["/login"]
    AUTH_CHECK -->|Да| HOME["/home"]
    LOGIN --> REGISTER["/register"]
    REGISTER --> LOGIN
    LOGIN --> HOME

    subgraph MAIN_TABS["Нижний навбар"]
        HOME["🏠 /home"]
        DICT_MAIN["📖 /dictionary"]
        PROFILE["👤 /profile"]
    end

    DICT_MAIN --> DICT_LEVEL["/dictionary/:level"]
    HOME --> LEARN_HUB["/learning"]
    LEARN_HUB --> SWIPE["/learning/swipe"]
    LEARN_HUB --> QUIZ["/learning/quiz"]
    LEARN_HUB --> WRITING["/learning/writing"]
    SWIPE --> RESULT["/learning/result"]
    QUIZ --> RESULT
    WRITING --> RESULT
    PROFILE --> SETTINGS["/settings"]
```

---

## 8. Экраны — описание

### 8.1. HomeScreen (🏠 Главная)

**Назначение:** Дашборд — точка входа после авторизации.

**Содержимое:**
- Приветствие: «Здравствуйте, {nickname}»
- **Серия дней (streak):** 🔥 {N} дней подряд
- **Ежедневная цель:**
  - Прогресс-бар: «Новых слов: {todayNewWords} / {dailyGoal}»
  - Прогресс-бар: «Повторений: {todayReviews} / {reviewsDue}»
- **Кнопка «Начать обучение»** → `/learning`
- **Слова для повторения сегодня:** число (если есть слова с `nextReview <= now`)

### 8.2. LearningHubScreen (📚 Хаб обучения)

**Назначение:** Выбор режима обучения.

**Содержимое — 3 карточки:**

| Режим | Описание | Какие слова |
|---|---|---|
| 🃏 **Карточки** | Свайп-карточки для знакомства с новыми словами | `status == unseen` |
| ❓ **Квиз** | 4 варианта ответа, en↔ru | `nextReview <= now` (SRS) |
| ✍️ **Написание** | Ввод слова вручную | `nextReview <= now` (SRS) |

Под каждой карточкой — сколько слов доступно для этого режима.

### 8.3. SwipeScreen (🃏 Карточки) — рефакторинг существующего

**Механика (без изменений):**
- Показывает слова со статусом `unseen`
- Свайп влево = «Знаю» → `status = mastered`
- Свайп вправо = «Учу» → `status = learning`, `nextReview = now + 1 день`
- Tap = перевернуть карточку (en ↔ ru)
- Лимит: настраиваемый (`dailyNewWordsGoal`)
- Счётчик: «Новых сегодня: {N} из {goal}»

**Изменения от текущего:**
- `_learnedTodayCount` → берётся из `UserStats.todayNewWords` (персистируется)
- Лимит 5 → из `UserSettings.dailyNewWordsGoal`
- По завершении → `/learning/result`

### 8.4. QuizScreen (❓ Квиз) — НОВЫЙ

**Механика:**
- Загружает слова, у которых `nextReview <= DateTime.now()`
- Случайная смена направлений внутри сессии:
  - En→Ru: показать английское слово → 4 русских варианта
  - Ru→En: показать русское слово → 4 английских варианта
- **10 вопросов** в сессии (или меньше, если слов для повторения мало)
- Правильный ответ → зелёный, следующий вопрос
- Неправильный → красный + показать правильный, следующий вопрос
- Каждый ответ → `SrsEngine.processAnswer()` → обновление `WordProgress`
- Прогресс-бар сверху: вопрос {N} из {total}
- По завершении → `/learning/result` с результатами

**Генерация вариантов:**
- 1 правильный + 3 случайных из того же уровня (или темы)
- Варианты не повторяются
- Если слов в уровне < 4 → добирать из соседних уровней

### 8.5. WritingScreen (✍️ Написание) — НОВЫЙ

**Механика:**
- Загружает слова, у которых `nextReview <= DateTime.now()`
- Показывает русское слово → пользователь вводит английское
- **10 слов** в сессии
- Проверка: расстояние Левенштейна ≤ 1 → считается правильным
- Правильно → зелёная обводка, следующее слово (через 1 сек)
- Неправильно → красная обводка + показать правильный ответ (через 2 сек)
- По завершении → `/learning/result`

**UI:**
- Русское слово крупно сверху
- Транскрипция английского слова (подсказка)
- Текстовое поле для ввода
- Кнопка «Проверить»
- Кнопка «Не помню» (= неправильный ответ → показать ответ)

### 8.6. SessionResultScreen — НОВЫЙ

**Содержимое:**
- «Отличная работа!» / «Можно лучше!» (по проценту правильных)
- Круговая диаграмма: правильные / неправильные
- Процент правильных ответов
- Список слов с ошибками (если были)
- Кнопка «На главную» → `/home`
- Кнопка «Ещё раз» → вернуться в тот же режим

### 8.7. DictionaryMainScreen (📖 Словарь) — рефакторинг

**Изменения:**
- Добавить переключатель: **«По уровням»** / **«По темам»**
- По уровням: 6 карточек (A1–C2) с количеством слов и прогрессом
- По темам: список тем с иконками и количеством слов

### 8.8. DictionaryLevelScreen — рефакторинг

**Изменения:**
- Три секции вместо двух:
  - **«Новые»** — `unseen`
  - **«На изучении»** — `learning` + `review`
  - **«Изучено»** — `mastered`
- Каждое слово показывает: en, ru, transcription, partOfSpeech, статус

### 8.9. ProfileScreen (👤 Профиль) — рефакторинг

**Содержимое:**
- Иконка аватара + никнейм + email
- **Статистика:**
  - 🔥 Серия дней: {currentStreak} (макс: {longestStreak})
  - 📚 Всего выучено: {totalWordsLearned} слов
  - 🎯 Точность квизов: {totalCorrect / (totalCorrect + totalWrong)}%
- ⚙️ Кнопка «Настройки» → `/settings`
- 🚪 Кнопка «Выйти»

### 8.10. SettingsScreen (⚙️ Настройки) — НОВЫЙ

**Содержимое:**
- **Ежедневная цель:** выбор из 5 / 10 / 15 / 20 новых слов
- **Уведомления:**
  - Вкл/Выкл тогл
  - Выбор времени (TimePicker)
- **О приложении:** версия

---

## 9. Стратегия синхронизации (Hive ↔ Firestore)

### 9.1. Схема

```mermaid
sequenceDiagram
    participant UI
    participant Cubit
    participant Repo as ProgressRepository
    participant Hive
    participant Firestore

    Note over UI,Firestore: Запуск приложения
    UI->>Cubit: loadWords()
    Cubit->>Repo: loadAllProgress(uid)
    Repo->>Hive: getAll()
    Hive-->>Repo: Map<id, WordProgress>
    Repo-->>Cubit: данные из Hive (мгновенно)
    Cubit-->>UI: отображаем
    Repo->>Firestore: getAll() (фоново)
    Firestore-->>Repo: облачные данные
    Repo->>Hive: merge (облачное новее? → перезаписать)
    Repo-->>Cubit: обновлённые данные
    Cubit-->>UI: обновляем если изменилось

    Note over UI,Firestore: Ответ на вопрос
    UI->>Cubit: answer(wordId, isCorrect)
    Cubit->>Repo: updateWordProgress(uid, progress)
    Repo->>Hive: put(progress, isSynced=false)
    Repo-->>Cubit: OK (мгновенно)
    Cubit-->>UI: обновляем
    Repo->>Firestore: set(progress) (фоново)
    Firestore-->>Repo: OK
    Repo->>Hive: put(progress, isSynced=true)
```

### 9.2. Правила мержа

- При конфликте побеждает запись с более поздним `lastReviewed`
- Если `isSynced == false` в Hive → при следующем подключении отправить в Firestore

### 9.3. Структура Firestore

```
users_progress/{uid}
├── words/                          # Sub-collection
│   ├── {wordId}/                   # Document per word
│   │   ├── status: "learning"
│   │   ├── consecutiveCorrect: 2
│   │   ├── totalCorrect: 5
│   │   ├── totalWrong: 1
│   │   ├── lastReviewed: Timestamp
│   │   ├── nextReview: Timestamp
│   │   └── firstSeen: Timestamp
│   └── ...
├── stats: {                        # Field in main document
│     currentStreak: 7,
│     longestStreak: 14,
│     lastStudyDate: Timestamp,
│     totalWordsLearned: 42,
│     totalQuizCorrect: 180,
│     totalQuizWrong: 23
│   }
```

> [!NOTE]
> Текущая структура Firestore (`learnedWords: [int], learningWords: [int]`) будет заменена на новую. Нужна миграция (одноразовый скрипт или проверка при первом запуске новой версии).

---

## 10. Зависимости (обновлённый pubspec.yaml)

### Добавить:
| Пакет | Назначение |
|---|---|
| `get_it` | DI / Service Locator |
| `hive_flutter` | ✅ Уже есть, начать использовать |
| `hive_generator` + `build_runner` (dev) | Кодогенерация Hive-адаптеров |
| `flutter_local_notifications` | Локальные уведомления |
| `timezone` | Для планирования уведомлений |

### Убрать:
| Пакет | Причина |
|---|---|
| `cupertino_icons` | Не используется |
| `flutter_card_swiper` | Оставить — используется для свайп-карточек |

### Оставить:
`flutter_bloc`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `flutter_svg`, `go_router` (начать использовать), `hive`, `hive_flutter`, `flutter_card_swiper`

---

## 11. DI — Service Locator (get_it)

```dart
// core/di/service_locator.dart
final sl = GetIt.instance;

Future<void> initDependencies() async {
  // --- Data Sources ---
  sl.registerLazySingleton(() => AssetWordsSource());
  sl.registerLazySingleton(() => HiveProgressSource());
  sl.registerLazySingleton(() => HiveSettingsSource());
  sl.registerLazySingleton(() => FirestoreProgressSource());
  sl.registerLazySingleton(() => FirebaseAuthSource());

  // --- Repositories ---
  sl.registerLazySingleton<WordsRepository>(
    () => WordsRepositoryImpl(sl<AssetWordsSource>()),
  );
  sl.registerLazySingleton<ProgressRepository>(
    () => ProgressRepositoryImpl(sl<HiveProgressSource>(), sl<FirestoreProgressSource>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl<FirebaseAuthSource>()),
  );
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl<HiveSettingsSource>()),
  );

  // --- Services ---
  sl.registerLazySingleton(() => SyncService(sl<HiveProgressSource>(), sl<FirestoreProgressSource>()));
  sl.registerLazySingleton(() => NotificationService());

  // --- Cubits ---
  sl.registerFactory(() => AuthCubit(sl<AuthRepository>()));
  sl.registerFactory(() => SwipeCubit(sl<WordsRepository>(), sl<ProgressRepository>(), sl<SettingsRepository>()));
  sl.registerFactory(() => QuizCubit(sl<WordsRepository>(), sl<ProgressRepository>()));
  sl.registerFactory(() => WritingCubit(sl<WordsRepository>(), sl<ProgressRepository>()));
  sl.registerFactory(() => DictionaryCubit(sl<WordsRepository>(), sl<ProgressRepository>()));
  sl.registerFactory(() => ProfileCubit(sl<ProgressRepository>(), sl<AuthRepository>()));
}
```

---

## 12. Инициализация приложения

```dart
// main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2. Hive
  await Hive.initFlutter();
  Hive.registerAdapter(WordProgressAdapter());
  Hive.registerAdapter(UserStatsAdapter());
  Hive.registerAdapter(UserSettingsAdapter());
  await Hive.openBox<WordProgress>('word_progress');
  await Hive.openBox<UserStats>('user_stats');
  await Hive.openBox<UserSettings>('user_settings');

  // 3. DI
  await initDependencies();

  // 4. Notifications
  await sl<NotificationService>().init();

  runApp(const MyApp());
}
```

---

## 13. План рефакторинга (порядок действий)

> [!IMPORTANT]
> Каждый шаг должен оставлять приложение в рабочем состоянии.

### Фаза 1: Фундамент (сначала)
1. ☑ Настроить Hive (адаптеры, init) 
2. ☑ Внедрить `get_it` — перевести существующие зависимости
3. ☑ Создать новые модели данных (`WordProgress`, `UserStats`, `UserSettings`)
4. ☑ Создать абстракции репозиториев и реализации
5. ☑ Реализовать `SrsEngine`
6. ☑ Вынести тему в `app/theme/`

### Фаза 2: Миграция существующего
7. ☑ Мигрировать навигацию на `go_router`
8. ☑ Рефакторинг `AuthCubit` → использовать `AuthRepository`
9. ☑ Рефакторинг `LearningCubit` → `SwipeCubit` (+ использовать `ProgressRepository`)
10. ☑ Рефакторинг `DictionaryCubit` → использовать новый `ProgressRepository`
11. ☑ Рефакторинг `DictionaryMainScreen` → добавить переключатель уровни/темы
12. ☑ Рефакторинг `ProfileScreen` → добавить статистику

### Фаза 3: Новые фичи
13. ☑ `HomeScreen` — дашборд
14. ☑ `LearningHubScreen` — выбор режима
15. ☑ `QuizScreen` + `QuizCubit`
16. ☑ `WritingScreen` + `WritingCubit`
17. ☑ `SessionResultScreen`
18. ☑ `SettingsScreen` + `SettingsRepository`
19. ☑ Реализовать `SyncService`
20. ☑ Реализовать `NotificationService`
21. ☑ Миграция данных Firestore (старый формат → новый)

### Фаза 4: Контент и полировка
22. ☑ Сгенерировать базу слов (3000–5000) с помощью нейросети
23. ☑ Настроить иконку приложения (`flutter_launcher_icons`)
24. ☑ Добавить splash screen
25. ☐ Общие виджеты (`shared/widgets/`)

---

## 14. Правила для разработчиков / нейросетей1

> [!CAUTION]
> Соблюдайте эти правила при написании кода.

1. **Кубиты НЕ обращаются напрямую к Firebase/Hive** — только через репозитории
2. **Репозитории получают зависимости через конструктор** — никаких `FirebaseAuth.instance` внутри
3. **Модель `Word` иммутабельна и не хранит прогресс** — прогресс отдельно в `WordProgress`
4. **Все состояния Cubit используют `Equatable`** — для оптимизации перерисовок
5. **Firestore-запись всегда fire-and-forget с обработкой ошибок** — не блокируем UI
6. **Hive-запись — синхронная и мгновенная** — UI обновляется сразу
7. **Навигация — только через `GoRouter`** — никаких `Navigator.push`
8. **Цвета и стили — только из `app/theme/`** — никаких хардкодов в виджетах
9. **Один репозиторий = один экземпляр** — через `get_it` (singleton)
10. **Русские комментарии в коде** — для согласованности с текущей кодовой базой
