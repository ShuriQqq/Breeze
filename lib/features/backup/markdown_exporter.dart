import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/journal_query_helper.dart';
import 'package:breeze/features/backup/backup_models.dart';

/// Exports Breeze days as human-readable `Journal/YYYY-MM-DD.md` + `media/`.
class MarkdownExporter {
  MarkdownExporter({
    required BreezeDatabase database,
    this.mediaStorage,
  }) : _db = database;

  final BreezeDatabase _db;
  final MediaStorageService? mediaStorage;

  Future<BackupExportResult> buildMarkdownArchive({DateTime? now}) async {
    final refNow = now ?? DateTime.now();
    final dayRows = await _db.raw.rawQuery(
      '''
      SELECT day_key, mood, banner_path, is_completed, completed_at, entry_count, word_count, updated_at
      FROM journal_days
      ORDER BY day_key ASC
      ''',
    );

    final archive = Archive();
    final packagedMedia = <String>{};
    var totalEntries = 0;

    for (final row in dayRows) {
      final day = JournalQueryHelper.mapDayRow(row);
      final entryRows = await _db.raw.rawQuery(
        '''
        SELECT id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at
        FROM journal_entries
        WHERE day_key = ?
        ORDER BY created_at ASC, id ASC
        ''',
        [day.dayKey],
      );
      final entries = await JournalQueryHelper.hydrateEntries(_db.raw, entryRows);
      totalEntries += entries.length;
      final blocks = MomentBlock.groupEntries(entries);

      final md = _formatDayMarkdown(day, blocks);
      final mdBytes = utf8.encode(md);
      archive.addFile(
        ArchiveFile('Journal/${day.dayKey}.md', mdBytes.length, mdBytes),
      );

      if (day.bannerPath != null && day.bannerPath!.startsWith('media/')) {
        await _addMediaOnce(archive, packagedMedia, day.bannerPath!);
      }
      for (final entry in entries) {
        for (final media in entry.media) {
          if (media.relativePath.startsWith('media/')) {
            await _addMediaOnce(archive, packagedMedia, media.relativePath);
          }
        }
      }
    }

    final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final stamp = DateKeyUtils.toDayKey(refNow);

    return BackupExportResult(
      bytes: zipBytes,
      suggestedFileName: 'breeze_markdown_$stamp.zip',
      dayCount: dayRows.length,
      entryCount: totalEntries,
      mediaCount: packagedMedia.length,
    );
  }

  Future<void> _addMediaOnce(
    Archive archive,
    Set<String> packaged,
    String relativePath,
  ) async {
    if (mediaStorage == null || packaged.contains(relativePath)) return;
    try {
      final file = mediaStorage!.resolveFile(relativePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
        packaged.add(relativePath);
      }
    } catch (_) {
      // Ignore missing local files during markdown export.
    }
  }

  String _formatDayMarkdown(JournalDay day, List<MomentBlock> blocks) {
    final buf = StringBuffer();
    buf.writeln('---');
    buf.writeln('date: ${day.dayKey}');
    if (day.mood != null) {
      buf.writeln('mood: ${day.mood!.storageKey}');
    }
    buf.writeln('completed: ${day.isCompleted}');
    if (day.bannerPath != null && day.bannerPath!.startsWith('media/')) {
      buf.writeln('banner: ../${day.bannerPath}');
    }
    buf.writeln('---');
    buf.writeln();

    final parsedDate = DateKeyUtils.parseDayKey(day.dayKey);
    buf.writeln('# ${DateFormat('MMMM d, yyyy').format(parsedDate)}');
    buf.writeln();

    for (final block in blocks) {
      buf.writeln('**${DateKeyUtils.formatTimeLabel(block.startedAt)}**');
      buf.writeln();
      for (final entry in block.entries) {
        final trimmed = entry.body.trim();
        if (trimmed.isNotEmpty) {
          buf.writeln(entry.isStarred ? '★ $trimmed' : trimmed);
          buf.writeln();
        }
        for (final media in entry.media) {
          buf.writeln('![photo](../${media.relativePath})');
          buf.writeln();
        }
      }
    }
    return buf.toString();
  }
}
