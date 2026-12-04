import 'package:shared_preferences/shared_preferences.dart';

/// Что приложение хранит на устройстве. Интерфейс нужен, чтобы в тестах подменить хранилище.
abstract interface class AppStore {
  Future<int> readLikes();
  Future<void> writeLikes(int value);
  Future<String?> readDuel();
  Future<void> writeDuel(String json);
}

class PrefsStore implements AppStore {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  static const _likesKey = 'likes';
  static const _duelKey = 'duel';

  @override
  Future<int> readLikes() async => await _prefs.getInt(_likesKey) ?? 0;

  @override
  Future<void> writeLikes(int value) => _prefs.setInt(_likesKey, value);

  @override
  Future<String?> readDuel() => _prefs.getString(_duelKey);

  @override
  Future<void> writeDuel(String json) => _prefs.setString(_duelKey, json);
}
