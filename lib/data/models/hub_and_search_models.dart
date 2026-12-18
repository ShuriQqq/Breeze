import 'package:flutter/foundation.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Single day cell in the Hub's 7-day Monday–Sunday kinetic rhythm strip.
@immutable
class WeekRhythmDay {
  const WeekRhythmDay({
    required this.dayKey,
    required this.date,
    required this.hasEntries,
    required this.isCompleted,
    required this.isToday,
  });

  final String dayKey;
  final DateTime date;
  final bool hasEntries;
  final bool isCompleted;
  final bool isToday;
}

/// Live streak & current-week activity metrics for the Today Hub.
@immutable
class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalActiveDays,
    required this.weekDays,
  });

  final int currentStreak;
  final int longestStreak;
  final int totalActiveDays;
  final List<WeekRhythmDay> weekDays;
}

/// Summary preview for a logged day used by Hub and Calendar cards.
@immutable
class DayPreview {
  const DayPreview({
    required this.day,
    required this.latestSnippet,
    required this.momentCount,
    required this.photoCount,
    required this.hasStarred,
  });

  final JournalDay day;
  final String latestSnippet;
  final int momentCount;
  final int photoCount;
  final bool hasStarred;
}

/// Sort options for offline FTS5 search results.
enum SearchSortOrder {
  relevance('Relevant'),
  newest('Newest'),
  oldest('Oldest');

  const SearchSortOrder(this.label);
  final String label;
}

/// Composable time range presets for [SearchFilter].
enum SearchTimeRange {
  all('Any time'),
  thisMonth('This month'),
  last3Months('Last 3 months'),
  thisYear('This year'),
  customMonth('Pick month');

  const SearchTimeRange(this.label);
  final String label;
}

/// Composable query + filter criteria for [SearchRepository].
@immutable
class SearchFilter {
  const SearchFilter({
    this.query = '',
    this.onlyPhotos = false,
    this.onlyStarred = false,
    this.mood,
    this.tag,
    this.timeRange = SearchTimeRange.all,
    this.customYear,
    this.customMonth,
    this.sortOrder = SearchSortOrder.relevance,
  });

  final String query;
  final bool onlyPhotos;
  final bool onlyStarred;
  final WeatherMood? mood;
  final String? tag;
  final SearchTimeRange timeRange;
  final int? customYear;
  final int? customMonth;
  final SearchSortOrder sortOrder;

  bool get hasActiveFilters =>
      onlyPhotos ||
      onlyStarred ||
      mood != null ||
      (tag != null && tag!.isNotEmpty) ||
      timeRange != SearchTimeRange.all;

  SearchFilter copyWith({
    String? query,
    bool? onlyPhotos,
    bool? onlyStarred,
    WeatherMood? mood,
    bool clearMood = false,
    String? tag,
    bool clearTag = false,
    SearchTimeRange? timeRange,
    int? customYear,
    int? customMonth,
    SearchSortOrder? sortOrder,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      onlyPhotos: onlyPhotos ?? this.onlyPhotos,
      onlyStarred: onlyStarred ?? this.onlyStarred,
      mood: clearMood ? null : (mood ?? this.mood),
      tag: clearTag ? null : (tag ?? this.tag),
      timeRange: timeRange ?? this.timeRange,
      customYear: customYear ?? this.customYear,
      customMonth: customMonth ?? this.customMonth,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

/// Filter criteria for the paginated vertical Timeline screen.
@immutable
class TimelineFilter {
  const TimelineFilter({
    this.onlyCovers = false,
    this.onlyCompleted = false,
    this.mood,
    this.jumpYear,
    this.jumpMonth,
  });

  final bool onlyCovers;
  final bool onlyCompleted;
  final WeatherMood? mood;
  final int? jumpYear;
  final int? jumpMonth;

  bool get hasJumpMonth => jumpYear != null && jumpMonth != null;

  bool get hasActiveFilters =>
      onlyCovers || onlyCompleted || mood != null || hasJumpMonth;

  /// Inclusive upper-bound `YYYY-MM-31` key when a jump month is active.
  String? get maxDayKey {
    if (!hasJumpMonth) return null;
    final y = jumpYear!.toString().padLeft(4, '0');
    final m = jumpMonth!.toString().padLeft(2, '0');
    return '$y-$m-31';
  }

  TimelineFilter copyWith({
    bool? onlyCovers,
    bool? onlyCompleted,
    WeatherMood? mood,
    bool clearMood = false,
    int? jumpYear,
    int? jumpMonth,
    bool clearJump = false,
  }) {
    return TimelineFilter(
      onlyCovers: onlyCovers ?? this.onlyCovers,
      onlyCompleted: onlyCompleted ?? this.onlyCompleted,
      mood: clearMood ? null : (mood ?? this.mood),
      jumpYear: clearJump ? null : (jumpYear ?? this.jumpYear),
      jumpMonth: clearJump ? null : (jumpMonth ?? this.jumpMonth),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineFilter &&
          onlyCovers == other.onlyCovers &&
          onlyCompleted == other.onlyCompleted &&
          mood == other.mood &&
          jumpYear == other.jumpYear &&
          jumpMonth == other.jumpMonth;

  @override
  int get hashCode =>
      Object.hash(onlyCovers, onlyCompleted, mood, jumpYear, jumpMonth);
}

/// Single paginated slice of logged days returned for [TimelineScreen].
@immutable
class TimelinePageResult {
  const TimelinePageResult({
    required this.items,
    required this.hasMore,
    required this.totalMatchingDays,
    required this.earliestDayKey,
  });

  final List<DayPreview> items;
  final bool hasMore;
  final int totalMatchingDays;
  final String? earliestDayKey;
}
