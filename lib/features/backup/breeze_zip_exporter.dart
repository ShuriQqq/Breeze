import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/features/backup/backup_models.dart';

/// Builds a self-contained, offline `.breeze.zip` backup archive.
class BreezeZipExporter {
  BreezeZipExporter({
    required BreezeDatabase database,
    this.mediaStorage,
  }) : _db = database;

  static const int currentSchemaVersion = 1;
  static const String appVersion = '1.0.0';

  final BreezeDatabase _db;
  final MediaStorageService? mediaStorage;

  Future<BackupExportResult> buildBackupArchive({
    DateTime? now,
    Map<String, Object?> preferences = const {},
  }) async {
    final refNow = now ?? DateTime.now();

    final dayRows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      ORDER BY day_key ASC
      ''',
    );
    final entryRows = await _db.raw.rawQuery(
      '''
      SELECT id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at
      FROM journal_entries
      ORDER BY day_key ASC, created_at ASC, id ASC
      ''',
    );
    final mediaRows = await _db.raw.rawQuery(
      '''
      SELECT id, entry_id, day_key, relative_path, width, height, size_bytes, sort_order, created_at
      FROM entry_media
      ORDER BY day_key ASC, entry_id ASC, sort_order ASC, id ASC
      ''',
    );
    final tagRows = await _db.raw.rawQuery(
      '''
      SELECT entry_id, tag
      FROM entry_tags
      ORDER BY entry_id ASC, tag ASC
      ''',
    );

    final archive = Archive();
    final uniqueMediaPaths = <String>{};
    var bannerCount = 0;

    for (final row in dayRows) {
      final banner = row['banner_path'] as String?;
      if (banner != null && banner.startsWith('media/')) {
        uniqueMediaPaths.add(banner);
        bannerCount++;
      }
    }
    for (final row in mediaRows) {
      final rel = row['relative_path'] as String?;
      if (rel != null && rel.startsWith('media/')) {
        uniqueMediaPaths.add(rel);
      }
    }

    var packagedMediaCount = 0;
    if (mediaStorage != null) {
      for (final relPath in uniqueMediaPaths) {
        try {
          final file = mediaStorage!.resolveFile(relPath);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            archive.addFile(ArchiveFile(relPath, bytes.length, bytes));
            packagedMediaCount++;
          }
        } catch (_) {
          // Skip invalid or missing local media paths safely.
        }
      }
    }

    final exportedAtIso = refNow.toUtc().toIso8601String();
    final manifestJson = jsonEncode({
      'app': 'Breeze',
      'appVersion': appVersion,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': exportedAtIso,
      'counts': {
        'days': dayRows.length,
        'entries': entryRows.length,
        'media': packagedMediaCount,
        'banners': bannerCount,
      },
    });

    final backupJson = jsonEncode({
      'schemaVersion': currentSchemaVersion,
      'exportedAt': exportedAtIso,
      'preferences': preferences,
      'days': dayRows,
      'entries': entryRows,
      'media': mediaRows,
      'tags': tagRows,
    });

    final manifestBytes = utf8.encode(manifestJson);
    final backupBytes = utf8.encode(backupJson);
    archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));
    archive.addFile(ArchiveFile('breeze_backup.json', backupBytes.length, backupBytes));

    final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final stamp = DateKeyUtils.toDayKey(refNow);

    return BackupExportResult(
      bytes: zipBytes,
      suggestedFileName: 'breeze_backup_$stamp.breeze.zip',
      dayCount: dayRows.length,
      entryCount: entryRows.length,
      mediaCount: packagedMediaCount,
    );
  }
}
