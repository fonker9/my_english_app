import 'package:hive/hive.dart';
import '../../models/card_plan.dart';
import '../../models/user_settings.dart';

/// Локальный источник данных (Hive) для настроек пользователя.
class HiveSettingsSource {
  static const String userSettingsBoxName = 'user_settings';
  static const String flipHintsBoxName = 'card_flip_hints';
  static const String cardPlansBoxName = 'card_plans';
  static const String _settingsKey = 'default';

  final Box<UserSettings>? _customBox;

  HiveSettingsSource({Box<UserSettings>? box}) : _customBox = box;

  Box<UserSettings> get _box =>
      _customBox ?? Hive.box<UserSettings>(userSettingsBoxName);

  /// Читает текущие настройки из Hive или возвращает значения по умолчанию.
  UserSettings getSettings() {
    return _box.get(_settingsKey) ?? UserSettings.defaults();
  }

  /// Сохраняет настройки в Hive.
  Future<void> saveSettings(UserSettings settings) async {
    await _box.put(_settingsKey, settings);
  }

  CardPlan? cardPlan(String uid) =>
      CardPlan.fromMap(Hive.box<Map>(cardPlansBoxName).get(uid));

  Future<void> saveCardPlan(String uid, CardPlan plan) =>
      Hive.box<Map>(cardPlansBoxName).put(uid, plan.toMap());

  /// Отметки хранятся отдельно от общих настроек и привязаны к аккаунту.
  Future<bool> claimFlipHint(String uid, int dayIndex) async {
    final hints = await Hive.openBox<bool>(flipHintsBoxName);
    final key = '$uid:$dayIndex';
    if (hints.containsKey(key)) return false;
    await hints.put(key, true);
    return true;
  }
}
