import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/data/providers/app_providers.dart';

/// Persisted capture, launch-mode, and local reminder preferences.
@immutable
class BreezeAppSettings {
  const BreezeAppSettings({
    this.launchToTodayStream = false,
    this.reminderEnabled = false,
    this.reminderHour = 20,
    this.reminderMinute = 0,
  });

  final bool launchToTodayStream;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;

  String get formattedReminderTime {
    final stamp = DateTime(2026, 1, 1, reminderHour, reminderMinute);
    return DateFormat('h:mm a').format(stamp);
  }

  BreezeAppSettings copyWith({
    bool? launchToTodayStream,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return BreezeAppSettings(
      launchToTodayStream: launchToTodayStream ?? this.launchToTodayStream,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<BreezeAppSettings> {
  AppSettingsNotifier(this._prefs) : super(_load(_prefs));

  static const keyLaunchToToday = 'breeze_launch_to_today';
  static const keyReminderEnabled = 'breeze_reminder_enabled';
  static const keyReminderHour = 'breeze_reminder_hour';
  static const keyReminderMinute = 'breeze_reminder_minute';

  final SharedPreferences _prefs;

  static BreezeAppSettings _load(SharedPreferences prefs) {
    final launchToToday = prefs.getBool(keyLaunchToToday) ?? false;
    final reminderEnabled = prefs.getBool(keyReminderEnabled) ?? false;
    final hour = (prefs.getInt(keyReminderHour) ?? 20).clamp(0, 23);
    final minute = (prefs.getInt(keyReminderMinute) ?? 0).clamp(0, 59);
    return BreezeAppSettings(
      launchToTodayStream: launchToToday,
      reminderEnabled: reminderEnabled,
      reminderHour: hour,
      reminderMinute: minute,
    );
  }

  Future<void> setLaunchToTodayStream(bool enabled) async {
    state = state.copyWith(launchToTodayStream: enabled);
    await _prefs.setBool(keyLaunchToToday, enabled);
  }

  Future<void> setReminder({
    required bool enabled,
    int? hour,
    int? minute,
  }) async {
    final nextHour = (hour ?? state.reminderHour).clamp(0, 23);
    final nextMinute = (minute ?? state.reminderMinute).clamp(0, 59);
    state = state.copyWith(
      reminderEnabled: enabled,
      reminderHour: nextHour,
      reminderMinute: nextMinute,
    );
    await _prefs.setBool(keyReminderEnabled, enabled);
    await _prefs.setInt(keyReminderHour, nextHour);
    await _prefs.setInt(keyReminderMinute, nextMinute);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, BreezeAppSettings>((ref) {
  return AppSettingsNotifier(ref.watch(sharedPreferencesProvider));
});

/// Overridden in `main.dart` when launched via home widget or `breeze://today`.
final initialLaunchToTodayProvider = Provider<bool>((ref) => false);

/// Incremented whenever the Home Widget, App Shortcut, or `breeze://today`
/// deep link asks to jump straight to Today's Stream with the keyboard open.
final todayCaptureRequestProvider = StateProvider<int>((ref) => 0);
