import '../data/app_database.dart';

class TimerPrefs {
  static const String _key = 'last_timer_seconds';

  static Future<int> getLastDurationSeconds() async =>
      await appDatabase.readInt(_key) ?? 60;

  static Future<void> setLastDurationSeconds(int seconds) =>
      appDatabase.writeInt(_key, seconds);
}