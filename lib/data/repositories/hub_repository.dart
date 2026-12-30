import 'dart:math' as math;
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/journal_query_helper.dart';

/// Read-focused queries for Today Hub streaks, memories, and Calendar grids.
class HubRepository {
  HubRepository({required BreezeDatabase database, math.Random? random})
      : _db = database,
        _random = random ?? math.Random();

  final BreezeDatabase _db;
  final math.Random _random;

  static final RegExp _whitespaceRegExp = RegExp(r'\s+');

  Stream<StreakSummary> watchStreakSummary([DateTime? now]) async* {
    yield await getStreakSummary(now);
    await for (final _ in _db.changes) {
      yield await getStreakSummary(now);
    }
  }

  Stream<List<DayPreview>> watchRecentDays({
    int limit = 8,
    String? excludeDayKey,
  }) async* {
    yield await getRecentDays(limit: limit, excludeDayKey: excludeDayKey);
    await for (final _ in _db.changes) {
      yield await getRecentDays(limit: limit, excludeDayKey: excludeDayKey);
    }
  }

  Stream<List<DayPreview>> watchOnThisDayMemories([DateTime? now]) async* {
    yield await getOnThisDayMemories(now);
    await for (final _ in _db.changes) {
      yield await getOnThisDayMemories(now);
    }
  }

  Stream<Map<String, JournalDay>> watchDaysInMonth(int year, int month) async* {
    yield await getDaysInMonth(year, month);
    await for (final _ in _db.changes) {
      yield await getDaysInMonth(year, month);
    }
  }

  Stream<DayPreview?> watchDayPreview(String dayKey) async* {
    yield await getDayPreview(dayKey);
    await for (final _ in _db.changes) {
      yield await getDayPreview(dayKey);
    }
  }

  Future<StreakSummary> getStreakSummary([DateTime? now]) async {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final todayKey = DateKeyUtils.toDayKey(today);

    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key, is_completed, entry_count
      FROM journal_days
      WHERE entry_count > 0 OR is_completed = 1
      ORDER BY day_key ASC
      ''',
    );

    final activeDates = <DateTime>[];
    final activeKeys = <String>{};
    final completedKeys = <String>{};

    for (final row in rows) {
      final key = row['day_key'] as String;
      final DateTime parsed;
      try {
        parsed = DateKeyUtils.parseDayKey(key);
      } on FormatException {
        continue;
      }
      if (!parsed.isAfter(today)) {
        activeDates.add(parsed);
        activeKeys.add(key);
        if ((row['is_completed'] as int) == 1) {
          completedKeys.add(key);
        }
      }
    }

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
    while (cursor != null && activeKeys.contains(DateKeyUtils.toDayKey(cursor))) {
      currentStreak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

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

    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    final weekDays = List.generate(7, (i) {
      final date = DateTime(monday.year, monday.month, monday.day + i);
      final key = DateKeyUtils.toDayKey(date);
      return WeekRhythmDay(
        dayKey: key,
        date: date,
        hasEntries: activeKeys.contains(key),
        isCompleted: completedKeys.contains(key),
        isToday: key == todayKey,
      );
    });

    return StreakSummary(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      totalActiveDays: activeDates.length,
      weekDays: weekDays,
    );
  }

  Future<List<DayPreview>> getRecentDays({
    int limit = 8,
    String? excludeDayKey,
  }) async {
    final rows = excludeDayKey == null
        ? await _db.raw.rawQuery(
            '''
            SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
            FROM journal_days
            WHERE entry_count > 0
            ORDER BY day_key DESC
            LIMIT ?
            ''',
            [limit],
          )
        : await _db.raw.rawQuery(
            '''
            SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
            FROM journal_days
            WHERE entry_count > 0 AND day_key != ?
            ORDER BY day_key DESC
            LIMIT ?
            ''',
            [excludeDayKey, limit],
          );
    return _hydrateDayPreviews(rows);
  }

  Future<List<DayPreview>> getOnThisDayMemories([DateTime? now]) async {
    final refNow = now ?? DateTime.now();
    final mm = refNow.month.toString().padLeft(2, '0');
    final dd = refNow.day.toString().padLeft(2, '0');
    final yearPrefix = '${refNow.year.toString().padLeft(4, '0')}-01-01';

    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      WHERE day_key LIKE ? AND day_key < ? AND entry_count > 0
      ORDER BY day_key DESC
      ''',
      ['%-$mm-$dd', yearPrefix],
    );
    return _hydrateDayPreviews(rows);
  }

  Future<String?> pickRandomPastDayKey({
    DateTime? now,
    String? excludeDayKey,
  }) async {
    final refNow = now ?? DateTime.now();
    final todayKey = DateKeyUtils.toDayKey(refNow);
    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key
      FROM journal_days
      WHERE day_key < ? AND (entry_count > 0 OR is_completed = 1)
      ORDER BY day_key DESC
      ''',
      [todayKey],
    );
    if (rows.isEmpty) return null;

    var candidates = rows.map((r) => r['day_key'] as String).toList();
    if (candidates.length >= 2 && excludeDayKey != null) {
      candidates = candidates.where((k) => k != excludeDayKey).toList();
    }
    return candidates[_random.nextInt(candidates.length)];
  }

  Future<Map<String, JournalDay>> getDaysInMonth(int year, int month) async {
    final ym =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      WHERE day_key >= ? AND day_key <= ?
      ''',
      ['$ym-01', '$ym-31'],
    );
    final map = <String, JournalDay>{};
    for (final row in rows) {
      final day = JournalQueryHelper.mapDayRow(row);
      map[day.dayKey] = day;
    }
    return map;
  }

  Future<DayPreview?> getDayPreview(String dayKey) async {
    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      WHERE day_key = ?
      ''',
      [dayKey],
    );
    if (rows.isEmpty) return null;
    final list = await _hydrateDayPreviews(rows);
    return list.firstOrNull;
  }

  Future<List<int>> getActiveYears() async {
    final rows = await _db.raw.rawQuery(
      'SELECT DISTINCT SUBSTR(day_key, 1, 4) AS yr FROM journal_days ORDER BY yr DESC',
    );
    return rows
        .map((r) => int.tryParse(r['yr'] as String? ?? ''))
        .whereType<int>()
        .toList();
  }

  /// Fetches a paginated slice of logged/completed days ordered newest-first
  /// for the vertical Timeline screen.
  Future<TimelinePageResult> getTimelinePage({
    int limit = 30,
    int offset = 0,
    TimelineFilter filter = const TimelineFilter(),
  }) async {
    final whereClauses = <String>['(entry_count > 0 OR is_completed = 1)'];
    final whereArgs = <Object?>[];

    if (filter.onlyCovers) {
      whereClauses.add("banner_path IS NOT NULL AND TRIM(banner_path) != ''");
    }
    if (filter.onlyCompleted) {
      whereClauses.add('is_completed = 1');
    }
    if (filter.mood != null) {
      whereClauses.add('mood = ?');
      whereArgs.add(filter.mood!.storageKey);
    }
    final maxKey = filter.maxDayKey;
    if (maxKey != null) {
      whereClauses.add('day_key <= ?');
      whereArgs.add(maxKey);
    }

    final whereSql = whereClauses.join(' AND ');

    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      WHERE $whereSql
      ORDER BY day_key DESC
      LIMIT ? OFFSET ?
      ''',
      [...whereArgs, limit + 1, offset],
    );

    final hasMore = rows.length > limit;
    final pageRows = hasMore ? rows.sublist(0, limit) : rows;
    final items = await _hydrateDayPreviews(pageRows);

    final metaRows = await _db.raw.rawQuery(
      '''
      SELECT COUNT(*) AS total_cnt, MIN(day_key) AS earliest_key
      FROM journal_days
      WHERE $whereSql
      ''',
      whereArgs,
    );
    final meta = metaRows.first;

    return TimelinePageResult(
      items: items,
      hasMore: hasMore,
      totalMatchingDays: (meta['total_cnt'] as int?) ?? 0,
      earliestDayKey: meta['earliest_key'] as String?,
    );
  }

  Future<List<DayPreview>> _hydrateDayPreviews(
    List<Map<String, Object?>> dayRows,
  ) async {
    if (dayRows.isEmpty) return const [];

    final days = <JournalDay>[];
    final dayKeys = <String>[];
    for (final row in dayRows) {
      final day = JournalQueryHelper.mapDayRow(row);
      days.add(day);
      dayKeys.add(day.dayKey);
    }

    final placeholders = List.filled(dayKeys.length, '?').join(',');

    final entryStatsRows = await _db.raw.rawQuery(
      '''
      SELECT
        day_key,
        COUNT(DISTINCT CASE WHEN block_id = '' THEN id ELSE block_id END) AS moment_cnt,
        COALESCE(MAX(is_starred), 0) AS any_starred
      FROM journal_entries
      WHERE day_key IN ($placeholders)
      GROUP BY day_key
      ''',
      dayKeys,
    );
    final momentCountByDay = <String, int>{};
    final starredByDay = <String, bool>{};
    for (final r in entryStatsRows) {
      final key = r['day_key'] as String;
      momentCountByDay[key] = (r['moment_cnt'] as int?) ?? 0;
      starredByDay[key] = ((r['any_starred'] as int?) ?? 0) == 1;
    }

    final mediaStatsRows = await _db.raw.rawQuery(
      '''
      SELECT day_key, COUNT(*) AS photo_cnt
      FROM entry_media
      WHERE day_key IN ($placeholders)
      GROUP BY day_key
      ''',
      dayKeys,
    );
    final photoCountByDay = <String, int>{};
    for (final r in mediaStatsRows) {
      photoCountByDay[r['day_key'] as String] = (r['photo_cnt'] as int?) ?? 0;
    }

    final snippetRows = await _db.raw.rawQuery(
      '''
      SELECT day_key, body
      FROM journal_entries
      WHERE day_key IN ($placeholders) AND TRIM(body) != ''
      ORDER BY day_key ASC, created_at DESC, id DESC
      ''',
      dayKeys,
    );
    final snippetByDay = <String, String>{};
    for (final r in snippetRows) {
      final key = r['day_key'] as String;
      if (snippetByDay.containsKey(key)) continue;
      final rawSnippet = (r['body'] as String? ?? '').trim();
      snippetByDay[key] = rawSnippet.replaceAll(_whitespaceRegExp, ' ');
    }

    return days.map((day) {
      final key = day.dayKey;
      return DayPreview(
        day: day,
        latestSnippet: snippetByDay[key] ?? '',
        momentCount: momentCountByDay[key] ?? 0,
        photoCount: photoCountByDay[key] ?? 0,
        hasStarred: starredByDay[key] ?? false,
      );
    }).toList(growable: false);
  }
}
