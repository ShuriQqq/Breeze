import 'package:flutter/foundation.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Four local time-of-day buckets for writing rhythm analysis.
enum TimeOfDaySlot {
  morning('Morning', '5–11 AM'),
  afternoon('Afternoon', '12–4 PM'),
  evening('Evening', '5–9 PM'),
  night('Night', '10 PM–4 AM');

  const TimeOfDaySlot(this.label, this.hoursLabel);

  final String label;
  final String hoursLabel;

  /// Maps a 24-hour clock hour (`0..23`, normalized if outside) to its slot.
  static TimeOfDaySlot fromHour(int hour) {
    final h = ((hour % 24) + 24) % 24;
    if (h >= 5 && h <= 11) return TimeOfDaySlot.morning;
    if (h >= 12 && h <= 16) return TimeOfDaySlot.afternoon;
    if (h >= 17 && h <= 21) return TimeOfDaySlot.evening;
    return TimeOfDaySlot.night;
  }
}

/// Entry count & proportion for one [TimeOfDaySlot].
@immutable
class TimeOfDayBucket {
  const TimeOfDayBucket({
    required this.slot,
    required this.entryCount,
    required this.share,
  });

  final TimeOfDaySlot slot;
  final int entryCount;
  final double share;
}

/// Single calendar cell in the activity heatmap grid.
@immutable
class HeatmapDayCell {
  const HeatmapDayCell({
    required this.dayKey,
    required this.date,
    required this.entryCount,
    required this.wordCount,
    required this.isCompleted,
    required this.isFuture,
    required this.intensityLevel,
  });

  final String dayKey;
  final DateTime date;
  final int entryCount;
  final int wordCount;
  final bool isCompleted;
  final bool isFuture;
  final int intensityLevel;

  /// Computes a `0..4` visual intensity level from day activity volume.
  static int computeIntensity({
    required int entryCount,
    required int wordCount,
    required bool isCompleted,
  }) {
    if (entryCount == 0 && !isCompleted) return 0;
    if (entryCount == 0 && isCompleted) return 1;
    if (entryCount == 1 && wordCount < 35) return 1;
    if (entryCount <= 2 && wordCount < 100) return 2;
    if (entryCount <= 4 && wordCount < 220) return 3;
    return 4;
  }
}

/// Granularity selector for the writing trend bar chart.
enum TrendGranularity {
  weekly('Weekly'),
  monthly('Monthly');

  const TrendGranularity(this.label);
  final String label;
}

/// Metric selector for the writing trend bar chart.
enum TrendMetric {
  entries('Thoughts'),
  words('Words');

  const TrendMetric(this.label);
  final String label;
}

/// Aggregated entry & word volume for one week or month period.
@immutable
class PeriodVolumePoint {
  const PeriodVolumePoint({
    required this.key,
    required this.label,
    required this.fullLabel,
    required this.entryCount,
    required this.wordCount,
    required this.activeDays,
  });

  final String key;
  final String label;
  final String fullLabel;
  final int entryCount;
  final int wordCount;
  final int activeDays;

  int valueFor(TrendMetric metric) =>
      metric == TrendMetric.entries ? entryCount : wordCount;
}

/// Frequency & share of a logged [WeatherMood].
@immutable
class MoodBreakdownItem {
  const MoodBreakdownItem({
    required this.mood,
    required this.dayCount,
    required this.share,
  });

  final WeatherMood mood;
  final int dayCount;
  final double share;
}

/// Complete SQLite-computed snapshot displayed by `StatsScreen`.
@immutable
class JournalStatsSnapshot {
  const JournalStatsSnapshot({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalActiveDays,
    required this.completedDays,
    required this.completionRate,
    required this.totalEntries,
    required this.totalWords,
    required this.totalPhotos,
    required this.avgWordsPerActiveDay,
    required this.heatmapWeeks,
    required this.timeOfDayBuckets,
    required this.weeklyTrend,
    required this.monthlyTrend,
    required this.moodBreakdown,
  });

  final int currentStreak;
  final int longestStreak;
  final int totalActiveDays;
  final int completedDays;
  final double completionRate;
  final int totalEntries;
  final int totalWords;
  final int totalPhotos;
  final double avgWordsPerActiveDay;
  final List<List<HeatmapDayCell>> heatmapWeeks;
  final List<TimeOfDayBucket> timeOfDayBuckets;
  final List<PeriodVolumePoint> weeklyTrend;
  final List<PeriodVolumePoint> monthlyTrend;
  final List<MoodBreakdownItem> moodBreakdown;

  bool get hasMoodData => moodBreakdown.isNotEmpty;

  TimeOfDayBucket? get peakTimeBucket {
    TimeOfDayBucket? best;
    for (final bucket in timeOfDayBuckets) {
      if (bucket.entryCount == 0) continue;
      if (best == null || bucket.entryCount > best.entryCount) {
        best = bucket;
      }
    }
    return best;
  }

  static const JournalStatsSnapshot empty = JournalStatsSnapshot(
    currentStreak: 0,
    longestStreak: 0,
    totalActiveDays: 0,
    completedDays: 0,
    completionRate: 0,
    totalEntries: 0,
    totalWords: 0,
    totalPhotos: 0,
    avgWordsPerActiveDay: 0,
    heatmapWeeks: [],
    timeOfDayBuckets: [
      TimeOfDayBucket(
        slot: TimeOfDaySlot.morning,
        entryCount: 0,
        share: 0,
      ),
      TimeOfDayBucket(
        slot: TimeOfDaySlot.afternoon,
        entryCount: 0,
        share: 0,
      ),
      TimeOfDayBucket(
        slot: TimeOfDaySlot.evening,
        entryCount: 0,
        share: 0,
      ),
      TimeOfDayBucket(
        slot: TimeOfDaySlot.night,
        entryCount: 0,
        share: 0,
      ),
    ],
    weeklyTrend: [],
    monthlyTrend: [],
    moodBreakdown: [],
  );
}
