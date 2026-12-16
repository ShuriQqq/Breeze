import 'package:uuid/uuid.dart';
import 'package:breeze/core/utils/text_utils.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/journal_query_helper.dart';

/// Single source of truth for Breeze journal days, entries, media, and tags.
class JournalRepository {
  JournalRepository({
    required BreezeDatabase database,
    this.mediaStorage,
    Uuid? uuid,
  })  : _db = database,
        _uuid = uuid ?? const Uuid();

  final BreezeDatabase _db;
  final MediaStorageService? mediaStorage;
  final Uuid _uuid;

  /// Reactive stream of [JournalDay] for [dayKey] (`YYYY-MM-DD`).
  Stream<JournalDay?> watchDay(String dayKey) async* {
    yield await getDay(dayKey);
    await for (final _ in _db.changes) {
      yield await getDay(dayKey);
    }
  }

  /// Reactive stream of chronological [JournalEntry] items for [dayKey].
  Stream<List<JournalEntry>> watchEntriesForDay(String dayKey) async* {
    yield await getEntriesForDay(dayKey);
    await for (final _ in _db.changes) {
      yield await getEntriesForDay(dayKey);
    }
  }

  /// Reactive stream of entries belonging to one [blockId] on [dayKey].
  Stream<List<JournalEntry>> watchEntriesForBlock(
    String dayKey,
    String blockId,
  ) async* {
    yield await getEntriesForBlock(dayKey, blockId);
    await for (final _ in _db.changes) {
      yield await getEntriesForBlock(dayKey, blockId);
    }
  }

  Future<JournalDay?> getDay(String dayKey) async {
    final rows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      WHERE day_key = ?
      ''',
      [dayKey],
    );
    if (rows.isEmpty) return null;
    return JournalQueryHelper.mapDayRow(rows.first);
  }

  Future<List<JournalEntry>> getEntriesForDay(String dayKey) async {
    final entryRows = await _db.raw.rawQuery(
      '''
      SELECT id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at
      FROM journal_entries
      WHERE day_key = ?
      ORDER BY created_at ASC, id ASC
      ''',
      [dayKey],
    );
    return JournalQueryHelper.hydrateEntries(_db.raw, entryRows);
  }

  Future<List<JournalEntry>> getEntriesForBlock(
    String dayKey,
    String blockId,
  ) async {
    final entryRows = await _db.raw.rawQuery(
      '''
      SELECT id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at
      FROM journal_entries
      WHERE day_key = ? AND block_id = ?
      ORDER BY created_at ASC, id ASC
      ''',
      [dayKey, blockId],
    );
    return JournalQueryHelper.hydrateEntries(_db.raw, entryRows);
  }

  /// Creates a new thought entry in [dayKey], lazily creating `journal_days`.
  Future<JournalEntry> addEntry({
    required String dayKey,
    required String body,
    List<StagedPhoto> photos = const [],
    DateTime? timestamp,
    String? targetBlockId,
  }) async {
    final trimmed = body.trimRight();
    if (trimmed.trim().isEmpty && photos.isEmpty) {
      throw ArgumentError('Cannot save an empty entry without photos.');
    }

    final now = timestamp ?? DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final entryId = _uuid.v4();
    final wordCount = TextUtils.countWords(trimmed);
    final tags = TextUtils.extractInlineTags(trimmed);
    final hasMedia = photos.isNotEmpty ? 1 : 0;

    final createdMedia = <EntryMedia>[];
    late final String resolvedBlockId;

    await _db.transaction((txn) async {
      await JournalQueryHelper.ensureDayExists(txn, dayKey, nowMs);
      resolvedBlockId = await JournalQueryHelper.resolveBlockId(
        txn,
        dayKey,
        now,
        targetBlockId: targetBlockId,
        newBlockId: _uuid.v4,
      );

      await txn.rawInsert(
        '''
        INSERT INTO journal_entries
          (id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, 0, ?, ?, ?)
        ''',
        [
          entryId,
          dayKey,
          resolvedBlockId,
          trimmed,
          wordCount,
          hasMedia,
          nowMs,
          nowMs,
        ],
      );

      for (var i = 0; i < photos.length; i++) {
        final photo = photos[i];
        final mediaId = _uuid.v4();
        await txn.rawInsert(
          '''
          INSERT INTO entry_media
            (id, entry_id, day_key, relative_path, width, height, size_bytes, sort_order, created_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            mediaId,
            entryId,
            dayKey,
            photo.relativePath,
            photo.width,
            photo.height,
            photo.sizeBytes,
            i,
            nowMs,
          ],
        );
        createdMedia.add(
          EntryMedia(
            id: mediaId,
            entryId: entryId,
            dayKey: dayKey,
            relativePath: photo.relativePath,
            width: photo.width,
            height: photo.height,
            sizeBytes: photo.sizeBytes,
            sortOrder: i,
            createdAt: now,
          ),
        );
      }

      for (final tag in tags) {
        await txn.rawInsert(
          'INSERT OR IGNORE INTO entry_tags (entry_id, tag) VALUES (?, ?)',
          [entryId, tag],
        );
      }

      if (_db.ftsMode != FtsMode.none) {
        await txn.rawInsert(
          'INSERT INTO entries_fts (entry_id, day_key, body) VALUES (?, ?, ?)',
          [entryId, dayKey, trimmed],
        );
      }

      await JournalQueryHelper.recomputeDayAggregates(txn, dayKey, nowMs);
    });

    _db.notifyChanged();

    return JournalEntry(
      id: entryId,
      dayKey: dayKey,
      blockId: resolvedBlockId,
      body: trimmed,
      wordCount: wordCount,
      isStarred: false,
      hasMedia: photos.isNotEmpty,
      createdAt: now,
      updatedAt: now,
      media: createdMedia,
      tags: tags,
    );
  }

  /// Updates an existing entry's body while preserving its original timestamp.
  Future<void> updateEntry(String entryId, String newBody) async {
    final trimmed = newBody.trimRight();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final wordCount = TextUtils.countWords(trimmed);
    final tags = TextUtils.extractInlineTags(trimmed);

    await _db.transaction((txn) async {
      final rows = await txn.rawQuery(
        'SELECT day_key, has_media FROM journal_entries WHERE id = ?',
        [entryId],
      );
      if (rows.isEmpty) return;
      final dayKey = rows.first['day_key'] as String;
      final hasMedia = (rows.first['has_media'] as int) == 1;
      if (trimmed.trim().isEmpty && !hasMedia) return;

      await txn.rawUpdate(
        '''
        UPDATE journal_entries
        SET body = ?, word_count = ?, updated_at = ?
        WHERE id = ?
        ''',
        [trimmed, wordCount, nowMs, entryId],
      );

      await txn.rawDelete('DELETE FROM entry_tags WHERE entry_id = ?', [entryId]);
      for (final tag in tags) {
        await txn.rawInsert(
          'INSERT OR IGNORE INTO entry_tags (entry_id, tag) VALUES (?, ?)',
          [entryId, tag],
        );
      }

      if (_db.ftsMode != FtsMode.none) {
        await txn.rawDelete(
          'DELETE FROM entries_fts WHERE entry_id = ?',
          [entryId],
        );
        await txn.rawInsert(
          'INSERT INTO entries_fts (entry_id, day_key, body) VALUES (?, ?, ?)',
          [entryId, dayKey, trimmed],
        );
      }

      await JournalQueryHelper.recomputeDayAggregates(txn, dayKey, nowMs);
    });

    _db.notifyChanged();
  }

  /// Toggles a `- [ ]` / `- [x]` checkbox at [lineIndex] inside [entryId].
  Future<void> toggleCheckbox(String entryId, int lineIndex) async {
    final rows = await _db.raw.rawQuery(
      'SELECT body FROM journal_entries WHERE id = ?',
      [entryId],
    );
    if (rows.isEmpty) return;
    final currentBody = rows.first['body'] as String;
    final updatedBody = TextUtils.toggleCheckboxAtLine(currentBody, lineIndex);
    if (updatedBody == currentBody) return;
    await updateEntry(entryId, updatedBody);
  }

  Future<void> toggleEntryStar(String entryId) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.raw.rawUpdate(
      '''
      UPDATE journal_entries
      SET is_starred = CASE WHEN is_starred = 1 THEN 0 ELSE 1 END,
          updated_at = ?
      WHERE id = ?
      ''',
      [nowMs, entryId],
    );
    _db.notifyChanged();
  }

  Future<void> setEntriesStarred(Set<String> entryIds, bool isStarred) async {
    if (entryIds.isEmpty) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final placeholders = List.filled(entryIds.length, '?').join(',');
    await _db.raw.rawUpdate(
      'UPDATE journal_entries SET is_starred = ?, updated_at = ? WHERE id IN ($placeholders)',
      [isStarred ? 1 : 0, nowMs, ...entryIds],
    );
    _db.notifyChanged();
  }

  /// Deletes [entryIds] by exact UUID (safe for non-contiguous multi-select)
  /// and returns snapshots so the UI can support Undo.
  Future<List<JournalEntry>> deleteEntries(
    Set<String> entryIds, {
    bool deleteMediaFiles = true,
  }) async {
    if (entryIds.isEmpty) return const [];

    final placeholders = List.filled(entryIds.length, '?').join(',');
    final idList = entryIds.toList();

    final snapshots = await _db.transaction((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at
        FROM journal_entries
        WHERE id IN ($placeholders)
        ORDER BY created_at ASC, id ASC
        ''',
        idList,
      );
      final hydrated = await JournalQueryHelper.hydrateEntries(txn, rows);
      if (hydrated.isEmpty) return hydrated;

      final affectedDays = hydrated.map((e) => e.dayKey).toSet();

      if (_db.ftsMode != FtsMode.none) {
        await txn.rawDelete(
          'DELETE FROM entries_fts WHERE entry_id IN ($placeholders)',
          idList,
        );
      }
      await txn.rawDelete(
        'DELETE FROM journal_entries WHERE id IN ($placeholders)',
        idList,
      );

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final dayKey in affectedDays) {
        await JournalQueryHelper.recomputeDayAggregates(txn, dayKey, nowMs);
        await JournalQueryHelper.cleanupDayIfEmpty(txn, dayKey);
      }

      return hydrated;
    });

    _db.notifyChanged();

    if (deleteMediaFiles && mediaStorage != null) {
      final orphanPaths = snapshots
          .expand((e) => e.media.map((m) => m.relativePath))
          .toSet();
      await deleteUnreferencedMediaFiles(orphanPaths);
    }

    return snapshots;
  }

  /// Deletes every entry belonging to [blockId] on [dayKey].
  Future<List<JournalEntry>> deleteBlock(
    String dayKey,
    String blockId, {
    bool deleteMediaFiles = true,
  }) async {
    final rows = await _db.raw.rawQuery(
      'SELECT id FROM journal_entries WHERE day_key = ? AND block_id = ?',
      [dayKey, blockId],
    );
    final ids = rows.map((r) => r['id'] as String).toSet();
    return deleteEntries(ids, deleteMediaFiles: deleteMediaFiles);
  }

  /// Deletes files for [relativePaths] that are no longer referenced in DB.
  Future<void> deleteUnreferencedMediaFiles(Set<String> relativePaths) async {
    if (relativePaths.isEmpty || mediaStorage == null) return;
    final toDelete = <String>[];
    for (final path in relativePaths) {
      final entryRefs = await _db.raw.rawQuery(
        'SELECT 1 FROM entry_media WHERE relative_path = ? LIMIT 1',
        [path],
      );
      final dayRefs = await _db.raw.rawQuery(
        'SELECT 1 FROM journal_days WHERE banner_path = ? LIMIT 1',
        [path],
      );
      if (entryRefs.isEmpty && dayRefs.isEmpty) {
        toDelete.add(path);
      }
    }
    if (toDelete.isNotEmpty) {
      await mediaStorage!.deleteRelativePaths(toDelete);
    }
  }

  /// Restores previously deleted entry snapshots (e.g. from an Undo SnackBar).
  Future<void> restoreEntries(List<JournalEntry> entries) async {
    if (entries.isEmpty) return;

    await _db.transaction((txn) async {
      await JournalQueryHelper.restoreEntriesInTxn(txn, _db.ftsMode, entries);
    });

    _db.notifyChanged();
  }

  Future<void> setDayMood(String dayKey, WeatherMood? mood) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      if (mood != null) {
        await JournalQueryHelper.ensureDayExists(txn, dayKey, nowMs);
        await txn.rawUpdate(
          'UPDATE journal_days SET mood = ?, updated_at = ? WHERE day_key = ?',
          [mood.storageKey, nowMs, dayKey],
        );
      } else {
        await txn.rawUpdate(
          'UPDATE journal_days SET mood = NULL, updated_at = ? WHERE day_key = ?',
          [nowMs, dayKey],
        );
        await JournalQueryHelper.cleanupDayIfEmpty(txn, dayKey);
      }
    });
    _db.notifyChanged();
  }

  Future<void> setDayCompleted(String dayKey, bool completed) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      if (completed) {
        await JournalQueryHelper.ensureDayExists(txn, dayKey, nowMs);
        await txn.rawUpdate(
          '''
          UPDATE journal_days
          SET is_completed = 1, completed_at = ?, updated_at = ?
          WHERE day_key = ?
          ''',
          [nowMs, nowMs, dayKey],
        );
      } else {
        await txn.rawUpdate(
          '''
          UPDATE journal_days
          SET is_completed = 0, completed_at = NULL, updated_at = ?
          WHERE day_key = ?
          ''',
          [nowMs, dayKey],
        );
        await JournalQueryHelper.cleanupDayIfEmpty(txn, dayKey);
      }
    });
    _db.notifyChanged();
  }

  /// Sets or clears the optional Notion-style cover banner for [dayKey].
  Future<void> setDayBanner(String dayKey, String? bannerPath) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final oldBanner = await _db.transaction((txn) async {
      final existing = await txn.rawQuery(
        'SELECT banner_path FROM journal_days WHERE day_key = ?',
        [dayKey],
      );
      final previous =
          existing.isEmpty ? null : existing.first['banner_path'] as String?;

      if (bannerPath != null) {
        await JournalQueryHelper.ensureDayExists(txn, dayKey, nowMs);
        await txn.rawUpdate(
          'UPDATE journal_days SET banner_path = ?, updated_at = ? WHERE day_key = ?',
          [bannerPath, nowMs, dayKey],
        );
      } else {
        await txn.rawUpdate(
          'UPDATE journal_days SET banner_path = NULL, updated_at = ? WHERE day_key = ?',
          [nowMs, dayKey],
        );
        await JournalQueryHelper.cleanupDayIfEmpty(txn, dayKey);
      }
      return previous;
    });

    _db.notifyChanged();

    if (oldBanner != null && oldBanner != bannerPath) {
      await deleteUnreferencedMediaFiles({oldBanner});
    }
  }

  /// Offline FTS5 (with FTS4 / LIKE fallback) search over entry bodies.
  Future<List<EntrySearchHit>> searchFts(
    String rawQuery, {
    int limit = 50,
  }) {
    return JournalQueryHelper.searchFts(_db, rawQuery, limit: limit);
  }
}
