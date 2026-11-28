
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService._();

  static final PreferencesService instance = PreferencesService._();

  late SharedPreferences _preferences;

  Future<void> init() async {
    _preferences = await SharedPreferences.getInstance();
  }

  // Theme preference
  String get themeMode {
    return _preferences.getString('themeMode') ?? 'dark';
  }

  Future<void> setThemeMode(String mode) async {
    await _preferences.setString('themeMode', mode);
  }

  // Notifications preference
  bool get notificationsEnabled {
    return _preferences.getBool('notificationsEnabled') ?? true;
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _preferences.setBool('notificationsEnabled', enabled);
  }
  // Daily Workout Reminder
  bool get workoutReminderEnabled {
    return _preferences.getBool('workoutReminderEnabled') ?? false;
  }

  Future<void> setWorkoutReminderEnabled(bool enabled) async {
    await _preferences.setBool('workoutReminderEnabled', enabled);
  }

  int get reminderHour {
    return _preferences.getInt('reminderHour') ?? 18;
  }

  int get reminderMinute {
    return _preferences.getInt('reminderMinute') ?? 0;
  }

  Future<void> setReminderTime({
    required int hour,
    required int minute,
  }) async {
    await _preferences.setInt('reminderHour', hour);
    await _preferences.setInt('reminderMinute', minute);
  }
}
