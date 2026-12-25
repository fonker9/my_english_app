import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_english_app/app/app.dart';
import 'package:my_english_app/app/splash_screen.dart';
import 'package:my_english_app/core/di/service_locator.dart';
import 'package:my_english_app/data/models/user_settings.dart';
import 'package:my_english_app/data/models/user_stats.dart';
import 'package:my_english_app/data/models/word_progress.dart';
import 'package:my_english_app/data/sources/local/hive_progress_source.dart';
import 'package:my_english_app/data/sources/local/hive_settings_source.dart';
import 'package:my_english_app/features/notifications/notification_service.dart';
import 'package:my_english_app/firebase_options.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SplashScreen(initialize: _initializeApp, child: MyApp()));
}
  
Future<void> _initializeApp() async {
  // 1. Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. Hive: регистрация адаптеров и открытие боксов
  await Hive.initFlutter();
  Hive.registerAdapter(WordProgressAdapter());
  Hive.registerAdapter(UserStatsAdapter());
  Hive.registerAdapter(UserSettingsAdapter());
  await Hive.openBox<WordProgress>(HiveProgressSource.wordProgressBoxName);
  await Hive.openBox<UserStats>(HiveProgressSource.userStatsBoxName);
  await Hive.openBox<UserSettings>(HiveSettingsSource.userSettingsBoxName);
  await Hive.openBox<Map>(HiveSettingsSource.cardPlansBoxName);

  // 3. DI (GetIt)
  await initDependencies();

  // 4. Notifications
  await sl<NotificationService>().init();
}
