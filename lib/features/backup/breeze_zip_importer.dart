import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/repositories/journal_query_helper.dart';
import 'package:breeze/features/backup/backup_models.dart';

/// Restores a `.breeze.zip` backup using Merge or Replace All semantics.
class BreezeZipImporter {
  BreezeZipImporter({
    required BreezeDatabase database,
    this.mediaStorage,
  }) : _db = database;

  final BreezeDatabase _db;
  final MediaStorageService? mediaStorage;

  static final RegExp _safeMediaPathRegExp =
      RegExp(r'^media/[a-zA-Z0-9._/-]+$');

  static bool isSafeMediaPath(String rawPath) {
    if (!_safeMediaPathRegExp.hasMatch(rawPath)) return false;
    if (rawPath.contains('..') || rawPath.startsWith('/')) return false;
    return true;
  }

  Future<BackupImportSummary> importBackupBytes(
    Uint8List zipBytes, {
    required BackupImportMode mode,
  }) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      throw const BackupFormatException(
        'Selected file is not a valid Breeze backup archive.',
      );
    }

    ArchiveFile? backupFile;
    final mediaFilesInZip = <String, Uint8List>{};

    for (final file in archive.files) {
      if (!file.isFile) continue;
      final normalized = file.name.replaceAll('\\', '/');
      if (normalized == 'breeze_backup.json') {
        backupFile = file;
      } else if (isSafeMediaPath(normalized)) {
        mediaFilesInZip[normalized] = Uint8List.fromList(file.content);
      }
    }

    if (backupFile == null) {
      throw const BackupFormatException(
        'Archive does not contain breeze_backup.json.',
      );
    }

    final Map<String, Object?> payload;
    try {
      final decoded = jsonDecode(utf8.decode(backupFile.content));
      if (decoded is! Map<String, Object?>) {
        throw const FormatException();
      }
      payload = decoded;
    } catch (_) {
      throw const BackupFormatException('Backup metadata JSON is malformed.');
    }

    final schemaVersion = payload['schemaVersion'];
    if (schemaVersion != 1) {
      throw BackupFormatException(
        'Unsupported backup schema version: $schemaVersion',
      );
    }

    final days = _asRowList(payload['days']);
    final entries = _asRowList(payload['entries']);
    final mediaRows = _asRowList(payload['media']);
    final tagRows = _asRowList(payload['tags']);
    final preferences = payload['preferences'] is Map<String, Object?>
        ? payload['preferences'] as Map<String, Object?>
        : null;

    final mediaByEntry = <String, List<Map<String, Object?>>>{};
    for (final m in mediaRows) {
      final entryId = m['entry_id'] as String? ?? '';
      if (entryId.isEmpty) continue;
      (mediaByEntry[entryId] ??= []).add(m);
    }

    final tagsByEntry = <String, List<String>>{};
    for (final t in tagRows) {
      final entryId = t['entry_id'] as String? ?? '';
      final tag = t['tag'] as String? ?? '';
      if (entryId.isEmpty || tag.isEmpty) continue;
      (tagsByEntry[entryId] ??= []).add(tag);
    }

    final referencedMediaPaths = <String>{};
    var daysImported = 0;
    var entriesInserted = 0;
    var entriesUpdated = 0;
    var entriesSkipped = 0;

    await _db.transaction((txn) async {
      final affectedDays = <String>{};

      if (mode == BackupImportMode.replaceAll) {
        await txn.rawDelete('DELETE FROM entry_tags');
        await txn.rawDelete('DELETE FROM entry_media');
        await txn.rawDelete('DELETE FROM journal_entries');
        await txn.rawDelete('DELETE FROM journal_days');
        if (_db.ftsMode != FtsMode.none) {
          await txn.rawDelete('DELETE FROM entries_fts');
        }
      }

      for (final day in days) {
        final dayKey = day['day_key'] as String? ?? '';
        if (dayKey.isEmpty) continue;
        affectedDays.add(dayKey);

        final rawBanner = day['banner_path'] as String?;
        final safeBanner =
            (rawBanner != null && isSafeMediaPath(rawBanner)) ? rawBanner : null;
        if (safeBanner != null) referencedMediaPaths.add(safeBanner);

        final insertedOrUpdated = await _upsertDay(
          txn,
          day,
          safeBanner: safeBanner,
          replaceAll: mode == BackupImportMode.replaceAll,
        );
        if (insertedOrUpdated) daysImported++;
      }

      for (final entry in entries) {
        final entryId = entry['id'] as String? ?? '';
        final dayKey = entry['day_key'] as String? ?? '';
        if (entryId.isEmpty || dayKey.isEmpty) continue;
        affectedDays.add(dayKey);

        await JournalQueryHelper.ensureDayExists(
          txn,
          dayKey,
          _asInt(entry['updated_at']),
        );

        final entryMedia = mediaByEntry[entryId] ?? const [];
        final entryTags = tagsByEntry[entryId] ?? const [];
        for (final m in entryMedia) {
          final rel = m['relative_path'] as String?;
          if (rel != null && isSafeMediaPath(rel)) {
            referencedMediaPaths.add(rel);
          }
        }

        if (mode == BackupImportMode.replaceAll) {
          await _insertEntryWithChildren(txn, entry, entryMedia, entryTags);
          entriesInserted++;
        } else {
          final outcome = await _mergeEntry(txn, entry, entryMedia, entryTags);
          if (outcome == _MergeOutcome.inserted) {
            entriesInserted++;
          } else if (outcome == _MergeOutcome.updated) {
            entriesUpdated++;
          } else {
            entriesSkipped++;
          }
        }
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final dayKey in affectedDays) {
        await JournalQueryHelper.recomputeDayAggregates(txn, dayKey, nowMs);
      }

      if (_db.ftsMode != FtsMode.none) {
        await txn.rawDelete('DELETE FROM entries_fts');
        await txn.rawInsert(
          'INSERT INTO entries_fts (entry_id, day_key, body) SELECT id, day_key, body FROM journal_entries',
        );
      }
    });

    var mediaRestored = 0;
    if (mediaStorage != null) {
      if (mode == BackupImportMode.replaceAll) {
        final mediaRoot = Directory(p.join(mediaStorage!.basePath, 'media'));
        if (await mediaRoot.exists()) {
          await mediaRoot.delete(recursive: true);
        }
      }
      for (final relPath in referencedMediaPaths) {
        final bytes = mediaFilesInZip[relPath];
        if (bytes == null) continue;
        final target = mediaStorage!.resolveFile(relPath);
        if (mode == BackupImportMode.merge && await target.exists()) {
          continue;
        }
        await target.parent.create(recursive: true);
        await target.writeAsBytes(bytes, flush: true);
        mediaRestored++;
      }
    }

    _db.notifyChanged();

    return BackupImportSummary(
      daysImported: daysImported,
      entriesInserted: entriesInserted,
      entriesUpdated: entriesUpdated,
      entriesSkipped: entriesSkipped,
      mediaRestored: mediaRestored,
      replacedAll: mode == BackupImportMode.replaceAll,
      restoredPreferences: preferences,
    );
  }

  Future<bool> _upsertDay(
    Transaction txn,
    Map<String, Object?> day, {
    required String? safeBanner,
    required bool replaceAll,
  }) async {
    final dayKey = day['day_key'] as String;
    final mood = day['mood'] as String?;
    final isCompleted = _asInt(day['is_completed']) == 1 ? 1 : 0;
    final completedAt = day['completed_at'] as int?;
    final entryCount = _asInt(day['entry_count']);
    final wordCount = _asInt(day['word_count']);
    final updatedAt = _asInt(day['updated_at']);

    if (replaceAll) {
      await txn.rawInsert(
        '''
        INSERT INTO journal_days
          (day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          dayKey,
          mood,
          safeBanner,
          isCompleted,
          completedAt,
          entryCount,
          wordCount,
          updatedAt,
        ],
      );
      return true;
    }

    final existingRows = await txn.rawQuery(
      'SELECT mood, banner_path, is_completed, completed_at, updated_at FROM journal_days WHERE day_key = ?',
      [dayKey],
    );
    if (existingRows.isEmpty) {
      await txn.rawInsert(
        '''
        INSERT INTO journal_days
          (day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          dayKey,
          mood,
          safeBanner,
          isCompleted,
          completedAt,
          entryCount,
          wordCount,
          updatedAt,
        ],
      );
      return true;
    }

    final ex = existingRows.first;
    final exUpdatedAt = _asInt(ex['updated_at']);
    final exCompleted = _asInt(ex['is_completed']) == 1;
    final mergedCompleted = (exCompleted || isCompleted == 1) ? 1 : 0;
    final mergedCompletedAt =
        (ex['completed_at'] as int?) ?? completedAt;
    final incomingNewer = updatedAt > exUpdatedAt;
    final mergedMood =
        (incomingNewer && mood != null) ? mood : (ex['mood'] as String? ?? mood);
    final mergedBanner = (incomingNewer && safeBanner != null)
        ? safeBanner
        : (ex['banner_path'] as String? ?? safeBanner);

    await txn.rawUpdate(
      '''
      UPDATE journal_days
      SET mood = ?, banner_path = ?, is_completed = ?, completed_at = ?, updated_at = ?
      WHERE day_key = ?
      ''',
      [
        mergedMood,
        mergedBanner,
        mergedCompleted,
        mergedCompletedAt,
        incomingNewer ? updatedAt : exUpdatedAt,
        dayKey,
      ],
    );
    return false;
  }

  Future<_MergeOutcome> _mergeEntry(
    Transaction txn,
    Map<String, Object?> entry,
    List<Map<String, Object?>> mediaRows,
    List<String> tags,
  ) async {
    final entryId = entry['id'] as String;
    final existing = await txn.rawQuery(
      'SELECT updated_at FROM journal_entries WHERE id = ?',
      [entryId],
    );
    if (existing.isEmpty) {
      await _insertEntryWithChildren(txn, entry, mediaRows, tags);
      return _MergeOutcome.inserted;
    }
    final exUpdatedAt = _asInt(existing.first['updated_at']);
    final incomingUpdatedAt = _asInt(entry['updated_at']);
    if (incomingUpdatedAt <= exUpdatedAt) {
      return _MergeOutcome.skipped;
    }

    await txn.rawDelete('DELETE FROM entry_media WHERE entry_id = ?', [entryId]);
    await txn.rawDelete('DELETE FROM entry_tags WHERE entry_id = ?', [entryId]);
    await txn.rawDelete('DELETE FROM journal_entries WHERE id = ?', [entryId]);
    await _insertEntryWithChildren(txn, entry, mediaRows, tags);
    return _MergeOutcome.updated;
  }

  Future<void> _insertEntryWithChildren(
    Transaction txn,
    Map<String, Object?> entry,
    List<Map<String, Object?>> mediaRows,
    List<String> tags,
  ) async {
    final entryId = entry['id'] as String;
    final dayKey = entry['day_key'] as String;
    final blockId = (entry['block_id'] as String?) ?? entryId;
    await txn.rawInsert(
      '''
      INSERT INTO journal_entries
        (id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        entryId,
        dayKey,
        blockId,
        entry['body'] as String? ?? '',
        _asInt(entry['word_count']),
        _asInt(entry['is_starred']) == 1 ? 1 : 0,
        _asInt(entry['has_media']) == 1 ? 1 : 0,
        _asInt(entry['created_at']),
        _asInt(entry['updated_at']),
      ],
    );

    for (final m in mediaRows) {
      final rel = m['relative_path'] as String? ?? '';
      if (!isSafeMediaPath(rel)) continue;
      await txn.rawInsert(
        '''
        INSERT INTO entry_media
          (id, entry_id, day_key, relative_path, width, height, size_bytes, sort_order, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          m['id'] as String,
          entryId,
          m['day_key'] as String? ?? dayKey,
          rel,
          m['width'] as int?,
          m['height'] as int?,
          _asInt(m['size_bytes']),
          _asInt(m['sort_order']),
          _asInt(m['created_at']),
        ],
      );
    }

    for (final tag in tags) {
      await txn.rawInsert(
        'INSERT OR IGNORE INTO entry_tags (entry_id, tag) VALUES (?, ?)',
        [entryId, tag],
      );
    }
  }

  static List<Map<String, Object?>> _asRowList(Object? value) {
    if (value is! List) return const [];
    return value.whereType<Map<String, Object?>>().toList(growable: false);
  }

  static int _asInt(Object? value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }
}

enum _MergeOutcome { inserted, updated, skipped }
