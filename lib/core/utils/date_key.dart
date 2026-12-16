import 'package:intl/intl.dart';

/// Utilities for Breeze's canonical `YYYY-MM-DD` day keys and display dates.
abstract final class DateKeyUtils {
  static final DateFormat _headerDateFormat = DateFormat('MMMM d');
  static final DateFormat _weekdayFormat = DateFormat('EEE');
  static final DateFormat _headerSubtitleFormat = DateFormat('EEE · yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final RegExp _dayKeyRegExp = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Formats [date] as a local `YYYY-MM-DD` key.
  static String toDayKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a strict `YYYY-MM-DD` [dayKey] into a local midnight [DateTime].
  ///
  /// Throws [FormatException] if [dayKey] is malformed or represents an invalid
  /// calendar date (e.g., `2026-02-30`).
  static DateTime parseDayKey(String dayKey) {
    final match = _dayKeyRegExp.firstMatch(dayKey);
    if (match == null) {
      throw FormatException('Invalid day key format: $dayKey');
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);

    if (month < 1 || month > 12 || day < 1 || day > 31) {
      throw FormatException('Invalid calendar date: $dayKey');
    }

    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      throw FormatException('Calendar rollover rejected: $dayKey');
    }
    return parsed;
  }

  /// Returns `true` when [a] and [b] fall on the same local calendar day.
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Returns `true` when [date] is today's local calendar date.
  static bool isToday(DateTime date, [DateTime? now]) {
    return isSameDay(date, now ?? DateTime.now());
  }

  /// Formats [date] as `December 14`.
  static String formatHeaderDate(DateTime date) {
    return _headerDateFormat.format(date);
  }

  /// Formats [date] as `Mon` for the current year, or `Mon · 2025` for other years.
  static String formatHeaderSubtitle(DateTime date, [DateTime? now]) {
    final currentYear = (now ?? DateTime.now()).year;
    if (date.year == currentYear) {
      return _weekdayFormat.format(date);
    }
    return _headerSubtitleFormat.format(date);
  }

  /// Formats [timestamp] as `8:45 AM`.
  static String formatTimeLabel(DateTime timestamp) {
    return _timeFormat.format(timestamp);
  }

  /// Returns `true` if [a] and [b] are at most 10 minutes apart.
  static bool isWithinTenMinutes(
    DateTime a,
    DateTime b, {
    Duration gap = const Duration(minutes: 10),
  }) {
    return a.difference(b).abs() <= gap;
  }
}
