import '../models/card_plan.dart';
import '../models/user_settings.dart';
import '../sources/local/hive_settings_source.dart';

/// Репозиторий локальных настроек приложения (только Hive).
abstract class SettingsRepository {
  /// Отсутствие выбора означает первый запуск для аккаунта на этом устройстве.
  CardPlan? cardPlan(String uid);
  Future<void> saveCardPlan(String uid, CardPlan plan);

  /// Загружает текущие настройки пользователя.
  Future<UserSettings> loadSettings();

  /// Сохраняет настройки пользователя.
  Future<void> saveSettings(UserSettings settings);

  /// Регистрирует первый показ подсказки для этого дня после регистрации.
  Future<bool> claimFlipHint(String uid, int dayIndex);
}

/// Реализация [SettingsRepository] поверх [HiveSettingsSource].
class SettingsRepositoryImpl implements SettingsRepository {
  final HiveSettingsSource _settingsSource;

  SettingsRepositoryImpl(this._settingsSource);

  @override
  CardPlan? cardPlan(String uid) => _settingsSource.cardPlan(uid);

  @override
  Future<void> saveCardPlan(String uid, CardPlan plan) =>
      _settingsSource.saveCardPlan(uid, plan);

  @override
  Future<UserSettings> loadSettings() async {
    return _settingsSource.getSettings();
  }

  @override
  Future<void> saveSettings(UserSettings settings) {
    return _settingsSource.saveSettings(settings);
  }

  @override
  Future<bool> claimFlipHint(String uid, int dayIndex) =>
      _settingsSource.claimFlipHint(uid, dayIndex);
}
