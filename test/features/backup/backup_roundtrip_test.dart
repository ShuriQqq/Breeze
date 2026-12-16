import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/data/repositories/search_repository.dart';
import 'package:breeze/features/backup/backup_models.dart';
import 'package:breeze/features/backup/breeze_zip_exporter.dart';
import 'package:breeze/features/backup/breeze_zip_importer.dart';
import 'package:breeze/features/backup/markdown_exporter.dart';

void main() {
  late Directory tempDir;
  late BreezeDatabase db;
  late MediaStorageService mediaStorage;
  late JournalRepository journalRepo;
  late BreezeZipExporter exporter;
  late BreezeZipImporter importer;
  late MarkdownExporter markdownExporter;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('breeze_backup_test_');
    db = await BreezeDatabase.openInMemory();
    mediaStorage = MediaStorageService(baseDirectory: tempDir);
    journalRepo = JournalRepository(database: db, mediaStorage: mediaStorage);
    exporter = BreezeZipExporter(database: db, mediaStorage: mediaStorage);
    importer = BreezeZipImporter(database: db, mediaStorage: mediaStorage);
    markdownExporter = MarkdownExporter(database: db, mediaStorage: mediaStorage);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<StagedPhoto> createSampleMediaFile(
    String name,
    List<int> contentBytes, {
    String subdir = '',
  }) async {
    final src = File(p.join(tempDir.path, name));
    await src.writeAsBytes(contentBytes, flush: true);
    final staged = await mediaStorage.persistExternalFile(
      src,
      now: DateTime(2026, 12, 14),
      subdir: subdir,
    );
    await src.delete();
    return staged;
  }

  test('exports .breeze.zip and round-trips all days, entries, tags, banners, photos, and FTS5 via replaceAll',
      () async {
    final banner = await createSampleMediaFile(
      'banner_src.jpg',
      [1, 2, 3, 4, 5, 6],
      subdir: 'banners',
    );
    final photo = await createSampleMediaFile(
      'photo_src.jpg',
      [10, 20, 30, 40, 50],
    );

    final e1 = await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: 'Morning walk with #gratitude\n- [x] Stretch',
      photos: [photo],
      timestamp: DateTime(2026, 12, 14, 8, 15),
    );
    final e2 = await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: 'Same 10-minute card thought',
      timestamp: DateTime(2026, 12, 14, 8, 18),
    );
    await journalRepo.setEntriesStarred({e1.id}, true);
    await journalRepo.setDayMood('2026-12-14', WeatherMood.breezy);
    await journalRepo.setDayBanner('2026-12-14', banner.relativePath);
    await journalRepo.setDayCompleted('2026-12-14', true);

    await journalRepo.addEntry(
      dayKey: '2026-12-15',
      body: 'Evening wind-down with herbal tea #calm',
      timestamp: DateTime(2026, 12, 15, 21, 5),
    );

    final exported = await exporter.buildBackupArchive(
      now: DateTime(2026, 12, 16),
      preferences: const {'palette': 'meadow', 'launchToTodayStream': true},
    );
    expect(exported.dayCount, 2);
    expect(exported.entryCount, 3);
    expect(exported.mediaCount, 2);
    expect(exported.suggestedFileName, 'breeze_backup_2026-12-16.breeze.zip');

    // Verify manifest.json contents inside the zip.
    final decodedZip = ZipDecoder().decodeBytes(exported.bytes);
    final manifestEntry = decodedZip.findFile('manifest.json');
    expect(manifestEntry, isNotNull);
    final manifest =
        jsonDecode(utf8.decode(manifestEntry!.content)) as Map<String, dynamic>;
    expect(manifest['schemaVersion'], 1);
    expect((manifest['counts'] as Map)['days'], 2);
    expect((manifest['counts'] as Map)['entries'], 3);

    // Wipe database & local media completely.
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM entry_tags');
      await txn.rawDelete('DELETE FROM entry_media');
      await txn.rawDelete('DELETE FROM journal_entries');
      await txn.rawDelete('DELETE FROM journal_days');
      if (db.ftsMode != FtsMode.none) {
        await txn.rawDelete('DELETE FROM entries_fts');
      }
    });
    final mediaRoot = Directory(p.join(tempDir.path, 'media'));
    if (await mediaRoot.exists()) {
      await mediaRoot.delete(recursive: true);
    }
    expect(await journalRepo.getDay('2026-12-14'), isNull);

    // Restore with Replace All.
    final summary = await importer.importBackupBytes(
      exported.bytes,
      mode: BackupImportMode.replaceAll,
    );
    expect(summary.replacedAll, isTrue);
    expect(summary.entriesInserted, 3);
    expect(summary.mediaRestored, 2);
    expect(summary.restoredPreferences?['palette'], 'meadow');

    final restoredDay = await journalRepo.getDay('2026-12-14');
    expect(restoredDay, isNotNull);
    expect(restoredDay!.mood, WeatherMood.breezy);
    expect(restoredDay.isCompleted, isTrue);
    expect(restoredDay.bannerPath, banner.relativePath);
    expect(await mediaStorage.resolveFile(banner.relativePath).exists(), isTrue);

    final restoredEntries = await journalRepo.getEntriesForDay('2026-12-14');
    expect(restoredEntries.length, 2);
    expect(restoredEntries[0].id, e1.id);
    expect(restoredEntries[0].blockId, e2.blockId);
    expect(restoredEntries[0].isStarred, isTrue);
    expect(restoredEntries[0].tags, ['gratitude']);
    expect(restoredEntries[0].media.single.relativePath, photo.relativePath);
    expect(
      await mediaStorage.resolveFile(photo.relativePath).readAsBytes(),
      [10, 20, 30, 40, 50],
    );

    // Confirm FTS5 index was rebuilt cleanly.
    final searchRepo = SearchRepository(database: db);
    final hits = await searchRepo.search(
      const SearchFilter(query: 'herbal'),
    );
    expect(hits.length, 1);
    expect(hits.single.entry.dayKey, '2026-12-15');
  });

  test('merge mode skips duplicates, updates newer edits, and preserves local progress', () async {
    final e1 = await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: 'Original note',
      timestamp: DateTime(2026, 12, 14, 9, 0),
    );
    await journalRepo.setDayCompleted('2026-12-14', true);

    final export1 = await exporter.buildBackupArchive(now: DateTime(2026, 12, 14));

    // Re-importing identical zip skips everything cleanly.
    final dupSummary = await importer.importBackupBytes(
      export1.bytes,
      mode: BackupImportMode.merge,
    );
    expect(dupSummary.entriesInserted, 0);
    expect(dupSummary.entriesUpdated, 0);
    expect(dupSummary.entriesSkipped, 1);

    // Add a local-only entry after export1.
    await journalRepo.addEntry(
      dayKey: '2026-12-15',
      body: 'Local-only thought',
      timestamp: DateTime(2026, 12, 15, 11, 0),
    );

    // Build a modified zip where e1 is newer and e2 is new.
    final incomingArchive = ZipDecoder().decodeBytes(export1.bytes);
    final backupFile = incomingArchive.findFile('breeze_backup.json')!;
    final json = jsonDecode(utf8.decode(backupFile.content)) as Map<String, dynamic>;
    final entries = (json['entries'] as List).cast<Map<String, dynamic>>();
    entries[0]['body'] = 'Edited elsewhere';
    entries[0]['word_count'] = 2;
    entries[0]['updated_at'] = e1.updatedAt.millisecondsSinceEpoch + 60000;
    entries.add({
      'id': 'incoming-new-entry',
      'day_key': '2026-12-14',
      'block_id': 'incoming-new-entry',
      'body': 'Added on another device',
      'word_count': 4,
      'is_starred': 0,
      'has_media': 0,
      'created_at': DateTime(2026, 12, 14, 15, 0).millisecondsSinceEpoch,
      'updated_at': DateTime(2026, 12, 14, 15, 0).millisecondsSinceEpoch,
    });
    final days = (json['days'] as List).cast<Map<String, dynamic>>();
    days[0]['is_completed'] = 0; // Should NOT unmark completed local day.

    final updatedArchive = Archive();
    final updatedBytes = utf8.encode(jsonEncode(json));
    updatedArchive.addFile(
      ArchiveFile('breeze_backup.json', updatedBytes.length, updatedBytes),
    );
    final mergedZip = Uint8List.fromList(ZipEncoder().encode(updatedArchive));

    final mergeSummary = await importer.importBackupBytes(
      mergedZip,
      mode: BackupImportMode.merge,
    );
    expect(mergeSummary.entriesInserted, 1);
    expect(mergeSummary.entriesUpdated, 1);

    final day14 = await journalRepo.getDay('2026-12-14');
    expect(day14!.isCompleted, isTrue);
    expect(day14.entryCount, 2);

    final day14Entries = await journalRepo.getEntriesForDay('2026-12-14');
    expect(day14Entries.map((e) => e.body).toList(), [
      'Edited elsewhere',
      'Added on another device',
    ]);
    final day15Entries = await journalRepo.getEntriesForDay('2026-12-15');
    expect(day15Entries.single.body, 'Local-only thought');
  });

  test('rejects invalid zips, unsupported schema versions, and ignores path-traversal entries', () async {
    await expectLater(
      importer.importBackupBytes(
        Uint8List.fromList([1, 2, 3, 4]),
        mode: BackupImportMode.merge,
      ),
      throwsA(isA<BackupFormatException>()),
    );

    final badSchemaArchive = Archive();
    final badJson = utf8.encode(jsonEncode({'schemaVersion': 99}));
    badSchemaArchive.addFile(
      ArchiveFile('breeze_backup.json', badJson.length, badJson),
    );
    badSchemaArchive.addFile(
      ArchiveFile('../../escape.txt', 4, [65, 66, 67, 68]),
    );
    await expectLater(
      importer.importBackupBytes(
        Uint8List.fromList(ZipEncoder().encode(badSchemaArchive)),
        mode: BackupImportMode.merge,
      ),
      throwsA(isA<BackupFormatException>()),
    );
    expect(File(p.join(tempDir.parent.path, 'escape.txt')).existsSync(), isFalse);
  });

  test('exports readable Markdown archive with YAML frontmatter, moment timestamps, and media', () async {
    final photo = await createSampleMediaFile('md_photo.jpg', [9, 8, 7]);
    final entry = await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: 'Sunrise over the hills',
      photos: [photo],
      timestamp: DateTime(2026, 12, 14, 6, 45),
    );
    await journalRepo.setEntriesStarred({entry.id}, true);
    await journalRepo.setDayMood('2026-12-14', WeatherMood.sunny);
    await journalRepo.setDayCompleted('2026-12-14', true);

    final mdExport =
        await markdownExporter.buildMarkdownArchive(now: DateTime(2026, 12, 16));
    expect(mdExport.suggestedFileName, 'breeze_markdown_2026-12-16.zip');
    expect(mdExport.dayCount, 1);
    expect(mdExport.entryCount, 1);
    expect(mdExport.mediaCount, 1);

    final archive = ZipDecoder().decodeBytes(mdExport.bytes);
    final mdFile = archive.findFile('Journal/2026-12-14.md');
    expect(mdFile, isNotNull);
    final mdText = utf8.decode(mdFile!.content);
    expect(mdText, contains('date: 2026-12-14'));
    expect(mdText, contains('mood: sunny'));
    expect(mdText, contains('completed: true'));
    expect(mdText, contains('**6:45 AM**'));
    expect(mdText, contains('★ Sunrise over the hills'));
    expect(mdText, contains('![photo](../${photo.relativePath})'));
    expect(archive.findFile(photo.relativePath), isNotNull);
  });
}
