import 'package:intl/intl.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/models/stats_models.dart';

/// SQLite-backed analytics repository powering Streaks & Stats.
class StatsRepository {
  StatsRepository({
    required BreezeDatabase database,
    int Function(int epochMs)? localHourResolver,
  })  : _db = database,
        _customHourResolver = localHourResolver;

  final BreezeDatabase _db;
  final int Function(int epochMs)? _customHourResolver;

  static final DateFormat _shortWeekFmt = DateFormat('M/d');
  static final DateFormat _fullWeekFmt = DateFormat('MMM d');
  static final DateFormat _shortMonthFmt = DateFormat('MMM');
  static final DateFormat _fullMonthFmt = DateFormat('MMMM yyyy');

  /// Reactive stream of [JournalStatsSnapshot], updating on any database edit.
  Stream<JournalStatsSnapshot> watchStatsSnapshot([DateTime? now]) async* {
    yield await getStatsSnapshot(now);
    await for (final _ in _db.changes) {
      yield await getStatsSnapshot(now);
    }
  }

  /// Computes a full [JournalStatsSnapshot] as of [now] from indexed tables.
  Future<JournalStatsSnapshot> getStatsSnapshot([
    DateTime? now,
    int heatmapWeeksCount = 52,
  ]) async {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final todayKey = DateKeyUtils.toDayKey(today);

    final dayRows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, is_completed, entry_count, word_count
      FROM journal_days
      ORDER BY day_key ASC
      ''',
    );

    final activeDates = <DateTime>[];
    final activeKeys = <String>{};
    final dayRecordByKey = <String, _DayRecord>{};
    var completedDays = 0;

    final moodCounts = <WeatherMood, int>{};
    var totalMoodDays = 0;

    for (final row in dayRows) {
      final key = row['day_key'] as String;
      final DateTime parsed;
      try {
        parsed = DateKeyUtils.parseDayKey(key);
      } on FormatException {
        continue;
      }
      if (parsed.isAfter(today)) continue;

      final entryCount = (row['entry_count'] as int?) ?? 0;
      final wordCount = (row['word_count'] as int?) ?? 0;
      final isCompleted = ((row['is_completed'] as int?) ?? 0) == 1;
      final mood = WeatherMood.fromStorage(row['mood'] as String?);

      final record = _DayRecord(
        dayKey: key,
        date: parsed,
        entryCount: entryCount,
        wordCount: wordCount,
        isCompleted: isCompleted,
        mood: mood,
      );
      dayRecordByKey[key] = record;

      final isActive = entryCount > 0 || isCompleted;
      if (isActive) {
        activeDates.add(parsed);
        activeKeys.add(key);
        if (isCompleted) completedDays++;
      }

      if (mood != null) {
        moodCounts[mood] = (moodCounts[mood] ?? 0) + 1;
        totalMoodDays++;
      }
    }

    // Current streak (alive if today OR yesterday is active; DST-safe steps).
    var currentStreak = 0;
    DateTime? cursor;
    if (activeKeys.contains(todayKey)) {
      cursor = today;
    } else {
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      if (activeKeys.contains(DateKeyUtils.toDayKey(yesterday))) {
        cursor = yesterday;
      }
    }
    while (cursor != null &&
        activeKeys.contains(DateKeyUtils.toDayKey(cursor))) {
      currentStreak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    // Longest streak across all active dates <= today.
    var longestStreak = 0;
    var run = 0;
    DateTime? prev;
    for (final date in activeDates) {
      if (prev != null &&
          DateKeyUtils.isSameDay(
            date,
            DateTime(prev.year, prev.month, prev.day + 1),
          )) {
        run++;
      } else {
        run = 1;
      }
      if (run > longestStreak) longestStreak = run;
      prev = date;
    }

    final totalActiveDays = activeDates.length;
    final completionRate =
        totalActiveDays == 0 ? 0.0 : completedDays / totalActiveDays;

    // Volume totals from indexed aggregate queries.
    final entryTotals = await _db.raw.rawQuery(
      'SELECT COUNT(*) AS entry_cnt, COALESCE(SUM(word_count), 0) AS word_sum FROM journal_entries',
    );
    final mediaTotals = await _db.raw.rawQuery(
      'SELECT COUNT(*) AS photo_cnt FROM entry_media',
    );
    final totalEntries = (entryTotals.first['entry_cnt'] as int?) ?? 0;
    final totalWords = (entryTotals.first['word_sum'] as int?) ?? 0;
    final totalPhotos = (mediaTotals.first['photo_cnt'] as int?) ?? 0;
    final avgWordsPerActiveDay =
        totalActiveDays == 0 ? 0.0 : totalWords / totalActiveDays;

    // Activity heatmap grid (Mon–Sun columns).
    final heatmapWeeks = _buildHeatmapWeeks(
      today: today,
      weeksCount: heatmapWeeksCount,
      dayRecordByKey: dayRecordByKey,
    );

    // Time-of-day rhythm buckets.
    // Note: Windows winsqlite3 returns NULL for SQLite's 'localtime' modifier,
    // so when the local timezone has no DST transition we apply the exact
    // offset directly in SQLite (returning <= 24 rows). For DST zones or custom
    // resolvers we fall back to exact per-timestamp DateTime conversion.
    final slotCounts = {
      for (final slot in TimeOfDaySlot.values) slot: 0,
    };
    var timeTotal = 0;
    final customResolver = _customHourResolver;
    final janOffset = DateTime(refNow.year, 1, 1).timeZoneOffset.inSeconds;
    final julOffset = DateTime(refNow.year, 7, 1).timeZoneOffset.inSeconds;
    if (customResolver == null && janOffset == julOffset) {
      final hourRows = await _db.raw.rawQuery(
        '''
        SELECT
          CAST(strftime('%H', (created_at / 1000) + ?, 'unixepoch') AS INTEGER) AS hr,
          COUNT(*) AS cnt
        FROM journal_entries
        GROUP BY hr
        ''',
        [janOffset],
      );
      for (final row in hourRows) {
        final hr = (row['hr'] as int?) ?? 0;
        final cnt = (row['cnt'] as int?) ?? 0;
        final slot = TimeOfDaySlot.fromHour(hr);
        slotCounts[slot] = (slotCounts[slot] ?? 0) + cnt;
        timeTotal += cnt;
      }
    } else {
      final timeRows = await _db.raw.rawQuery(
        'SELECT created_at FROM journal_entries',
      );
      timeTotal = timeRows.length;
      final resolveHour = customResolver ??
          (int ms) => DateTime.fromMillisecondsSinceEpoch(ms).hour;
      for (final row in timeRows) {
        final ms = row['created_at'] as int;
        final slot = TimeOfDaySlot.fromHour(resolveHour(ms));
        slotCounts[slot] = (slotCounts[slot] ?? 0) + 1;
      }
    }
    final timeOfDayBuckets = TimeOfDaySlot.values.map((slot) {
      final count = slotCounts[slot] ?? 0;
      return TimeOfDayBucket(
        slot: slot,
        entryCount: count,
        share: timeTotal == 0 ? 0.0 : count / timeTotal,
      );
    }).toList(growable: false);

    // Weekly (last 8 weeks) & Monthly (last 6 months) trend series.
    final weeklyTrend = _buildWeeklyTrend(today: today, records: dayRecordByKey);
    final monthlyTrend = _buildMonthlyTrend(today: today, records: dayRecordByKey);

    // Mood breakdown (only moods with dayCount > 0).
    final moodBreakdown = moodCounts.entries
        .map(
          (e) => MoodBreakdownItem(
            mood: e.key,
            dayCount: e.value,
            share: totalMoodDays == 0 ? 0.0 : e.value / totalMoodDays,
          ),
        )
        .toList()
      ..sort((a, b) {
        final byCount = b.dayCount.compareTo(a.dayCount);
        if (byCount != 0) return byCount;
        return a.mood.index.compareTo(b.mood.index);
      });

    return JournalStatsSnapshot(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      totalActiveDays: totalActiveDays,
      completedDays: completedDays,
      completionRate: completionRate,
      totalEntries: totalEntries,
      totalWords: totalWords,
      totalPhotos: totalPhotos,
      avgWordsPerActiveDay: avgWordsPerActiveDay,
      heatmapWeeks: heatmapWeeks,
      timeOfDayBuckets: timeOfDayBuckets,
      weeklyTrend: weeklyTrend,
      monthlyTrend: monthlyTrend,
      moodBreakdown: List<MoodBreakdownItem>.unmodifiable(moodBreakdown),
    );
  }

  List<List<HeatmapDayCell>> _buildHeatmapWeeks({
    required DateTime today,
    required int weeksCount,
    required Map<String, _DayRecord> dayRecordByKey,
  }) {
    final safeWeeks = weeksCount < 1 ? 1 : weeksCount;
    final currentWeekMonday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    final startMonday = DateTime(
      currentWeekMonday.year,
      currentWeekMonday.month,
      currentWeekMonday.day - (safeWeeks - 1) * 7,
    );

    return List.generate(safeWeeks, (w) {
      final weekStart = DateTime(
        startMonday.year,
        startMonday.month,
        startMonday.day + w * 7,
      );
      return List.generate(7, (d) {
        final date = DateTime(weekStart.year, weekStart.month, weekStart.day + d);
        final key = DateKeyUtils.toDayKey(date);
        final isFuture = date.isAfter(today);
        if (isFuture) {
          return HeatmapDayCell(
            dayKey: key,
            date: date,
            entryCount: 0,
            wordCount: 0,
            isCompleted: false,
            isFuture: true,
            intensityLevel: 0,
          );
        }
        final rec = dayRecordByKey[key];
        final entryCount = rec?.entryCount ?? 0;
        final wordCount = rec?.wordCount ?? 0;
        final isCompleted = rec?.isCompleted ?? false;
        return HeatmapDayCell(
          dayKey: key,
          date: date,
          entryCount: entryCount,
          wordCount: wordCount,
          isCompleted: isCompleted,
          isFuture: false,
          intensityLevel: HeatmapDayCell.computeIntensity(
            entryCount: entryCount,
            wordCount: wordCount,
            isCompleted: isCompleted,
          ),
        );
      }, growable: false);
    }, growable: false);
  }

  List<PeriodVolumePoint> _buildWeeklyTrend({
    required DateTime today,
    required Map<String, _DayRecord> records,
  }) {
    final currentMonday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    final weekEntries = <String, int>{};
    final weekWords = <String, int>{};
    final weekActive = <String, int>{};

    for (final rec in records.values) {
      final monday = DateTime(
        rec.date.year,
        rec.date.month,
        rec.date.day - (rec.date.weekday - 1),
      );
      final wKey = DateKeyUtils.toDayKey(monday);
      weekEntries[wKey] = (weekEntries[wKey] ?? 0) + rec.entryCount;
      weekWords[wKey] = (weekWords[wKey] ?? 0) + rec.wordCount;
      if (rec.entryCount > 0 || rec.isCompleted) {
        weekActive[wKey] = (weekActive[wKey] ?? 0) + 1;
      }
    }

    return List.generate(8, (i) {
      final start = DateTime(
        currentMonday.year,
        currentMonday.month,
        currentMonday.day - (7 - i) * 7,
      );
      final end = DateTime(start.year, start.month, start.day + 6);
      final key = DateKeyUtils.toDayKey(start);
      return PeriodVolumePoint(
        key: key,
        label: _shortWeekFmt.format(start),
        fullLabel: '${_fullWeekFmt.format(start)} – ${_fullWeekFmt.format(end)}',
        entryCount: weekEntries[key] ?? 0,
        wordCount: weekWords[key] ?? 0,
        activeDays: weekActive[key] ?? 0,
      );
    }, growable: false);
  }

  List<PeriodVolumePoint> _buildMonthlyTrend({
    required DateTime today,
    required Map<String, _DayRecord> records,
  }) {
    final monthEntries = <String, int>{};
    final monthWords = <String, int>{};
    final monthActive = <String, int>{};

    for (final rec in records.values) {
      final mKey =
          '${rec.date.year.toString().padLeft(4, '0')}-${rec.date.month.toString().padLeft(2, '0')}';
      monthEntries[mKey] = (monthEntries[mKey] ?? 0) + rec.entryCount;
      monthWords[mKey] = (monthWords[mKey] ?? 0) + rec.wordCount;
      if (rec.entryCount > 0 || rec.isCompleted) {
        monthActive[mKey] = (monthActive[mKey] ?? 0) + 1;
      }
    }

    return List.generate(6, (i) {
      final monthStart = DateTime(today.year, today.month - (5 - i), 1);
      final key =
          '${monthStart.year.toString().padLeft(4, '0')}-${monthStart.month.toString().padLeft(2, '0')}';
      return PeriodVolumePoint(
        key: key,
        label: _shortMonthFmt.format(monthStart),
        fullLabel: _fullMonthFmt.format(monthStart),
        entryCount: monthEntries[key] ?? 0,
        wordCount: monthWords[key] ?? 0,
        activeDays: monthActive[key] ?? 0,
      );
    }, growable: false);
  }
}

class _DayRecord {
  const _DayRecord({
    required this.dayKey,
    required this.date,
    required this.entryCount,
    required this.wordCount,
    required this.isCompleted,
    required this.mood,
  });

  final String dayKey;
  final DateTime date;
  final int entryCount;
  final int wordCount;
  final bool isCompleted;
  final WeatherMood? mood;
}
