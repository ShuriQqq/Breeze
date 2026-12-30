import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Shared hydration, row mapping, and FTS5/FTS4/LIKE query helpers.
abstract final class JournalQueryHelper {
  /// Maps a raw `journal_days` SQLite row to a [JournalDay].
  static JournalDay mapDayRow(Map<String, Object?> row) {
    return JournalDay(
      dayKey: row['day_key'] as String,
      mood: WeatherMood.fromStorage(row['mood'] as String?),
      bannerPath: row['banner_path'] as String?,
      isCompleted: (row['is_completed'] as int) == 1,
      completedAt: row['completed_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row['completed_at'] as int),
      entryCount: row['entry_count'] as int,
      wordCount: row['word_count'] as int,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }

  /// Hydrates raw `journal_entries` rows with their attached `entry_media`
  /// and `entry_tags` in two batched queries.
  static Future<List<JournalEntry>> hydrateEntries(
    DatabaseExecutor executor,
    List<Map<String, Object?>> entryRows,
  ) async {
    if (entryRows.isEmpty) return const [];

    final ids = entryRows.map((r) => r['id'] as String).toList();
    final placeholders = List.filled(ids.length, '?').join(',');

    final mediaRows = await executor.rawQuery(
      '''
      SELECT id, entry_id, day_key, relative_path, width, height, size_bytes, sort_order, created_at
      FROM entry_media
      WHERE entry_id IN ($placeholders)
      ORDER BY sort_order ASC, created_at ASC
      ''',
      ids,
    );
    final mediaByEntry = <String, List<EntryMedia>>{};
    for (final r in mediaRows) {
      final entryId = r['entry_id'] as String;
      (mediaByEntry[entryId] ??= []).add(
        EntryMedia(
          id: r['id'] as String,
          entryId: entryId,
          dayKey: r['day_key'] as String,
          relativePath: r['relative_path'] as String,
          width: r['width'] as int?,
          height: r['height'] as int?,
          sizeBytes: r['size_bytes'] as int,
          sortOrder: r['sort_order'] as int,
          createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        ),
      );
    }

    final tagRows = await executor.rawQuery(
      'SELECT entry_id, tag FROM entry_tags WHERE entry_id IN ($placeholders)',
      ids,
    );
    final tagsByEntry = <String, List<String>>{};
    for (final r in tagRows) {
      final entryId = r['entry_id'] as String;
      (tagsByEntry[entryId] ??= []).add(r['tag'] as String);
    }

    return entryRows.map((r) {
      final id = r['id'] as String;
      final rawBlock = r['block_id'] as String?;
      return JournalEntry(
        id: id,
        dayKey: r['day_key'] as String,
        blockId: (rawBlock != null && rawBlock.isNotEmpty) ? rawBlock : id,
        body: r['body'] as String,
        wordCount: r['word_count'] as int,
        isStarred: (r['is_starred'] as int) == 1,
        hasMedia: (r['has_media'] as int) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int),
        media: mediaByEntry[id] ?? const [],
        tags: tagsByEntry[id] ?? const [],
      );
    }).toList(growable: false);
  }

  /// Offline FTS5 (with FTS4 / LIKE fallback) search over entry bodies.
  static Future<List<EntrySearchHit>> searchFts(
    BreezeDatabase database,
    String rawQuery, {
    int limit = 50,
  }) async {
    final tokens = tokenizeQuery(rawQuery);
    if (tokens.isEmpty) return const [];

    final List<Map<String, Object?>> rows;
    if (database.ftsMode == FtsMode.fts5) {
      final ftsQuery = tokens.map((t) => '"$t"*').join(' ');
      rows = await database.raw.rawQuery(
        '''
        SELECT
          e.id, e.day_key, e.block_id, e.body, e.word_count, e.is_starred, e.has_media,
          e.created_at, e.updated_at,
          snippet(entries_fts, 2, '[', ']', '…', 14) AS hit_snippet
        FROM entries_fts
        JOIN journal_entries e ON e.id = entries_fts.entry_id
        WHERE entries_fts MATCH ?
        ORDER BY bm25(entries_fts), e.created_at DESC
        LIMIT ?
        ''',
        [ftsQuery, limit],
      );
    } else if (database.ftsMode == FtsMode.fts4) {
      final ftsQuery = tokens.map((t) => '$t*').join(' ');
      rows = await database.raw.rawQuery(
        '''
        SELECT
          e.id, e.day_key, e.block_id, e.body, e.word_count, e.is_starred, e.has_media,
          e.created_at, e.updated_at,
          snippet(entries_fts, '[', ']', '…', 2, 14) AS hit_snippet
        FROM entries_fts
        JOIN journal_entries e ON e.id = entries_fts.entry_id
        WHERE entries_fts MATCH ?
        ORDER BY e.created_at DESC
        LIMIT ?
        ''',
        [ftsQuery, limit],
      );
    } else {
      final clauses = tokens.map((_) => 'LOWER(e.body) LIKE ?').join(' AND ');
      final args = <Object?>[
        ...tokens.map((t) => '%${t.toLowerCase()}%'),
        limit,
      ];
      rows = await database.raw.rawQuery(
        '''
        SELECT
          e.id, e.day_key, e.block_id, e.body, e.word_count, e.is_starred, e.has_media,
          e.created_at, e.updated_at,
          e.body AS hit_snippet
        FROM journal_entries e
        WHERE $clauses
        ORDER BY e.created_at DESC
        LIMIT ?
        ''',
        args,
      );
    }

    final snippetsById = <String, String>{};
    for (final row in rows) {
      snippetsById[row['id'] as String] = (row['hit_snippet'] as String?) ?? '';
    }
    final entries = await hydrateEntries(database.raw, rows);
    return entries
        .map(
          (e) => EntrySearchHit(
            entry: e,
            snippet: snippetsById[e.id] ?? e.body,
          ),
        )
        .toList(growable: false);
  }

  static final RegExp _queryWhitespaceRegExp = RegExp(r'\s+');
  static final RegExp _nonWordRegExp = RegExp(r'[^\p{L}\p{N}_]', unicode: true);

  /// Tokenizes arbitrary search text into safe alphanumeric words for FTS5/FTS4.
  static List<String> tokenizeQuery(String rawQuery) {
    final cleaned = rawQuery.trim();
    if (cleaned.isEmpty) return const [];
    return cleaned
        .split(_queryWhitespaceRegExp)
        .map((t) => t.replaceAll(_nonWordRegExp, ''))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  /// Ensures a `journal_days` row exists for [dayKey].
  static Future<void> ensureDayExists(
    DatabaseExecutor executor,
    String dayKey,
    int nowMs,
  ) async {
    await executor.rawInsert(
      '''
      INSERT OR IGNORE INTO journal_days
        (day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at)
      VALUES (?, NULL, NULL, 0, NULL, 0, 0, ?)
      ''',
      [dayKey, nowMs],
    );
  }

  /// Recomputes `entry_count` and `word_count` for [dayKey].
  static Future<void> recomputeDayAggregates(
    DatabaseExecutor executor,
    String dayKey,
    int nowMs,
  ) async {
    await executor.rawUpdate(
      '''
      UPDATE journal_days
      SET
        entry_count = (SELECT COUNT(*) FROM journal_entries WHERE day_key = ?),
        word_count  = COALESCE((SELECT SUM(word_count) FROM journal_entries WHERE day_key = ?), 0),
        updated_at  = ?
      WHERE day_key = ?
      ''',
      [dayKey, dayKey, nowMs, dayKey],
    );
  }

  /// Deletes the `journal_days` row if it has zero entries, no mood, and is not completed.
  static Future<void> cleanupDayIfEmpty(
    DatabaseExecutor executor,
    String dayKey,
  ) async {
    await executor.rawDelete(
      '''
      DELETE FROM journal_days
      WHERE day_key = ?
        AND entry_count = 0
        AND mood IS NULL
        AND banner_path IS NULL
        AND is_completed = 0
      ''',
      [dayKey],
    );
  }

  /// Resolves `block_id` for a new entry on [dayKey] at [now].
  static Future<String> resolveBlockId(
    Transaction txn,
    String dayKey,
    DateTime now, {
    String? targetBlockId,
    required String Function() newBlockId,
  }) async {
    if (targetBlockId != null && targetBlockId.isNotEmpty) {
      return targetBlockId;
    }
    final latest = await txn.rawQuery(
      '''
      SELECT id, block_id, created_at
      FROM journal_entries
      WHERE day_key = ?
      ORDER BY created_at DESC, id DESC
      LIMIT 1
      ''',
      [dayKey],
    );
    if (latest.isNotEmpty) {
      final latestAt = DateTime.fromMillisecondsSinceEpoch(
        latest.first['created_at'] as int,
      );
      if (DateKeyUtils.isWithinTenMinutes(now, latestAt)) {
        final existingBlock = latest.first['block_id'] as String?;
        if (existingBlock != null && existingBlock.isNotEmpty) {
          return existingBlock;
        }
        return latest.first['id'] as String;
      }
    }
    return newBlockId();
  }

  /// Restores previously deleted [entries] inside [txn].
  static Future<void> restoreEntriesInTxn(
    Transaction txn,
    FtsMode ftsMode,
    List<JournalEntry> entries,
  ) async {
    final affectedDays = <String>{};
    for (final entry in entries) {
      affectedDays.add(entry.dayKey);
      await ensureDayExists(
        txn,
        entry.dayKey,
        entry.updatedAt.millisecondsSinceEpoch,
      );

      await txn.rawInsert(
        '''
        INSERT OR REPLACE INTO journal_entries
          (id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          entry.id,
          entry.dayKey,
          entry.blockId,
          entry.body,
          entry.wordCount,
          entry.isStarred ? 1 : 0,
          entry.hasMedia ? 1 : 0,
          entry.createdAt.millisecondsSinceEpoch,
          entry.updatedAt.millisecondsSinceEpoch,
        ],
      );

      for (final media in entry.media) {
        await txn.rawInsert(
          '''
          INSERT OR REPLACE INTO entry_media
            (id, entry_id, day_key, relative_path, width, height, size_bytes, sort_order, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            media.id,
            media.entryId,
            media.dayKey,
            media.relativePath,
            media.width,
            media.height,
            media.sizeBytes,
            media.sortOrder,
            media.createdAt.millisecondsSinceEpoch,
          ],
        );
      }

      for (final tag in entry.tags) {
        await txn.rawInsert(
          'INSERT OR IGNORE INTO entry_tags (entry_id, tag) VALUES (?, ?)',
          [entry.id, tag],
        );
      }

      if (ftsMode != FtsMode.none) {
        await txn.rawDelete(
          'DELETE FROM entries_fts WHERE entry_id = ?',
          [entry.id],
        );
        await txn.rawInsert(
          'INSERT INTO entries_fts (entry_id, day_key, body) VALUES (?, ?, ?)',
          [entry.id, entry.dayKey, entry.body],
        );
      }
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final dayKey in affectedDays) {
      await recomputeDayAggregates(txn, dayKey, nowMs);
    }
  }
}
