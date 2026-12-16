import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/repositories/hub_repository.dart';
import 'package:breeze/data/repositories/journal_repository.dart';

/// Platform bridge for Android Home Widget, App Shortcuts, and local reminders.
abstract final class BreezeSystemService {
  static const MethodChannel _systemChannel =
      MethodChannel('com.breeze.breeze/system');
  static const MethodChannel _reminderChannel =
      MethodChannel('com.breeze.breeze/reminder');
  static const String _androidWidgetProviderName = 'BreezeWidgetProvider';
  static const String _quickActionToday = 'today_journal';

  /// Returns `true` when cold-launched from the Android widget, reminder, or `breeze://today`.
  static Future<bool> checkInitialLaunchToToday() async {
    if (!Platform.isAndroid) return false;
    try {
      final widgetUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (widgetUri != null &&
          widgetUri.scheme == 'breeze' &&
          widgetUri.host == 'today') {
        return true;
      }
    } catch (_) {
      // Ignore if running in an environment without HomeWidget binding.
    }
    try {
      final triggered =
          await _systemChannel.invokeMethod<bool>('consumeInitialOpenToday');
      return triggered ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Syncs streak & today's status into the Android Home Screen Widget.
  static Future<void> syncHomeWidget({
    required HubRepository hubRepository,
    required JournalRepository journalRepository,
    DateTime? now,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final refNow = now ?? DateTime.now();
      final todayKey = DateKeyUtils.toDayKey(refNow);
      final streak = await hubRepository.getStreakSummary(refNow);
      final todayDay = await journalRepository.getDay(todayKey);

      final count = todayDay?.entryCount ?? 0;
      final isCompleted = todayDay?.isCompleted ?? false;
      final streakDays = streak.currentStreak;

      final String todaySummary;
      if (isCompleted) {
        todaySummary = 'Done ✨';
      } else if (count > 0) {
        todaySummary = count == 1 ? '1 note' : '$count notes';
      } else if (streakDays > 0) {
        todaySummary = 'Start today';
      } else {
        todaySummary = 'Tap to write';
      }

      final status = streakDays > 0
          ? '🔥 ${streakDays}d · $todaySummary'
          : todaySummary;

      await HomeWidget.saveWidgetData<int>('streak_count', streakDays);
      await HomeWidget.saveWidgetData<String>(
        'today_date',
        DateFormat('MMM d').format(refNow),
      );
      await HomeWidget.saveWidgetData<String>('today_status', status);
      await HomeWidget.updateWidget(androidName: _androidWidgetProviderName);
    } catch (_) {
      // Ignore widget sync errors on unsupported launchers/environments.
    }
  }

  static Future<bool> canPinWidget() async {
    if (!Platform.isAndroid) return false;
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestPinWidget() async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.requestPinWidget(
        androidName: _androidWidgetProviderName,
      );
    } catch (_) {
      // Ignore launcher pin failures gracefully.
    }
  }

  /// Registers Quick Actions, widget taps, and warm deep-link listeners.
  static StreamSubscription<Uri?>? listenForLaunchTriggers({
    required VoidCallback onOpenToday,
  }) {
    if (!Platform.isAndroid) return null;

    _systemChannel.setMethodCallHandler((call) async {
      if (call.method == 'openToday') {
        onOpenToday();
      }
    });

    try {
      const quickActions = QuickActions();
      quickActions.initialize((type) {
        if (type == _quickActionToday) {
          onOpenToday();
        }
      });
      quickActions.setShortcutItems(const [
        ShortcutItem(
          type: _quickActionToday,
          localizedTitle: "Today's Journal",
        ),
      ]);
    } catch (_) {
      // Ignore if quick_actions cannot bind in tests.
    }

    try {
      return HomeWidget.widgetClicked.listen((uri) {
        if (uri == null || (uri.scheme == 'breeze' && uri.host == 'today')) {
          onOpenToday();
        }
      });
    } catch (_) {
      return null;
    }
  }

  static Future<bool> requestReminderPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _reminderChannel.invokeMethod<bool>(
            'requestNotificationPermission',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _reminderChannel.invokeMethod<void>('scheduleDailyReminder', {
        'hour': hour,
        'minute': minute,
      });
    } catch (_) {
      // Ignore if alarm scheduling is unavailable.
    }
  }

  static Future<void> cancelDailyReminder() async {
    if (!Platform.isAndroid) return;
    try {
      await _reminderChannel.invokeMethod<void>('cancelDailyReminder');
    } catch (_) {
      // Ignore if alarm scheduling is unavailable.
    }
  }
}
