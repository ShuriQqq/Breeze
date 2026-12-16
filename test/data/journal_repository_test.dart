import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/journal_repository.dart';

void main() {
  late BreezeDatabase db;
  late Directory tempDir;
  late MediaStorageService mediaStorage;
  late JournalRepository repo;

  setUp(() async {
    db = await BreezeDatabase.openInMemory();
    tempDir = await Directory.systemTemp.createTemp('breeze_repo_test_');
    mediaStorage = MediaStorageService(baseDirectory: tempDir);
    repo = JournalRepository(database: db, mediaStorage: mediaStorage);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('detects FTS5 on Windows winsqlite3', () {
    expect(db.ftsMode, FtsMode.fts5);
  });

  test('prevents ghost day rows and cleans up when empty', () async {
    const dayKey = '2026-12-14';
    expect(await repo.getDay(dayKey), isNull);

    final entry = await repo.addEntry(dayKey: dayKey, body: 'First thought');
    expect((await repo.getDay(dayKey))?.entryCount, 1);

    await repo.deleteEntries({entry.id});
    expect(await repo.getDay(dayKey), isNull);
  });

  test('keeps rapid entries lossless and preserves created_at on edit', () async {
    const dayKey = '2026-12-14';
    final t1 = DateTime(2026, 12, 14, 9, 0);
    final t2 = DateTime(2026, 12, 14, 9, 3);

    final e1 = await repo.addEntry(dayKey: dayKey, body: 'One #Work', timestamp: t1);
    final e2 = await repo.addEntry(dayKey: dayKey, body: '- [ ] Two', timestamp: t2);

    final entries = await repo.getEntriesForDay(dayKey);
    expect(entries.length, 2);
    expect(entries[0].tags, ['work']);

    await repo.updateEntry(e1.id, 'One updated #Focus');
    final afterEdit = await repo.getEntriesForDay(dayKey);
    expect(afterEdit[0].createdAt, t1);
    expect(afterEdit[0].body, 'One updated #Focus');
    expect(afterEdit[0].tags, ['focus']);

    await repo.toggleCheckbox(e2.id, 0);
    expect((await repo.getEntriesForDay(dayKey))[1].body, '- [x] Two');
  });

  test('non-contiguous bulk delete and Undo restore keep middle entry intact', () async {
    const dayKey = '2026-12-14';
    final e1 = await repo.addEntry(
      dayKey: dayKey,
      body: 'Entry A',
      timestamp: DateTime(2026, 12, 14, 8, 0),
    );
    final e2 = await repo.addEntry(
      dayKey: dayKey,
      body: 'Entry B',
      timestamp: DateTime(2026, 12, 14, 8, 5),
    );
    final e3 = await repo.addEntry(
      dayKey: dayKey,
      body: 'Entry C',
      timestamp: DateTime(2026, 12, 14, 8, 9),
    );

    final deleted = await repo.deleteEntries({e1.id, e3.id}, deleteMediaFiles: false);
    final remaining = await repo.getEntriesForDay(dayKey);
    expect(remaining.map((e) => e.id).toList(), [e2.id]);

    await repo.restoreEntries(deleted);
    final restored = await repo.getEntriesForDay(dayKey);
    expect(restored.map((e) => e.body).toList(), ['Entry A', 'Entry B', 'Entry C']);
  });

  test('deletes orphan media files on permanent entry delete', () async {
    const dayKey = '2026-12-14';
    final sourceImg = File('${tempDir.path}/sample.jpg');
    await sourceImg.writeAsBytes([1, 2, 3, 4]);
    final staged = await mediaStorage.persistExternalFile(sourceImg);
    final storedFile = mediaStorage.resolveFile(staged.relativePath);
    expect(await storedFile.exists(), isTrue);

    final entry = await repo.addEntry(
      dayKey: dayKey,
      body: 'Photo note',
      photos: [staged],
    );
    expect((await repo.getEntriesForDay(dayKey)).first.media.length, 1);

    await repo.deleteEntries({entry.id}, deleteMediaFiles: true);
    expect(await storedFile.exists(), isFalse);
  });

  test('persists mood and completion state and supports FTS5 search', () async {
    const dayKey = '2026-12-14';
    await repo.setDayMood(dayKey, WeatherMood.breezy);
    await repo.setDayCompleted(dayKey, true);
    await repo.addEntry(dayKey: dayKey, body: 'Watched the coastal sunset glow');

    final day = await repo.getDay(dayKey);
    expect(day?.mood, WeatherMood.breezy);
    expect(day?.isCompleted, isTrue);

    final hits = await repo.searchFts('coastal sun');
    expect(hits.length, 1);
    expect(hits.first.entry.dayKey, dayKey);

    await repo.setDayMood(dayKey, null);
    await repo.setDayCompleted(dayKey, false);
    expect((await repo.getDay(dayKey))?.entryCount, 1);
  });

  test('setDayBanner persists bannerPath, cleans up old banner, and cleans empty day', () async {
    const dayKey = '2026-12-14';
    final img1 = File('${tempDir.path}/banner1.jpg')..writeAsBytesSync([1, 2, 3]);
    final img2 = File('${tempDir.path}/banner2.jpg')..writeAsBytesSync([4, 5, 6]);
    final staged1 = await mediaStorage.persistExternalFile(img1, subdir: 'banners');
    final staged2 = await mediaStorage.persistExternalFile(img2, subdir: 'banners');

    await repo.setDayBanner(dayKey, staged1.relativePath);
    expect((await repo.getDay(dayKey))?.bannerPath, staged1.relativePath);
    expect(mediaStorage.resolveFile(staged1.relativePath).existsSync(), isTrue);

    // Replacing banner deletes old unreferenced banner file.
    await repo.setDayBanner(dayKey, staged2.relativePath);
    expect((await repo.getDay(dayKey))?.bannerPath, staged2.relativePath);
    expect(mediaStorage.resolveFile(staged1.relativePath).existsSync(), isFalse);
    expect(mediaStorage.resolveFile(staged2.relativePath).existsSync(), isTrue);

    // Clearing banner on an otherwise empty day deletes the file and ghost day row.
    await repo.setDayBanner(dayKey, null);
    expect(await repo.getDay(dayKey), isNull);
    expect(mediaStorage.resolveFile(staged2.relativePath).existsSync(), isFalse);
  });

  test('groups within 10 min by blockId, splits after 10 min, and appends via targetBlockId', () async {
    const dayKey = '2026-12-14';
    final t1 = DateTime(2026, 12, 14, 9, 0);
    final t2 = DateTime(2026, 12, 14, 9, 6);
    final t3 = DateTime(2026, 12, 14, 9, 25);
    final t4 = DateTime(2026, 12, 14, 17, 15);

    final e1 = await repo.addEntry(dayKey: dayKey, body: 'Morning 1', timestamp: t1);
    final e2 = await repo.addEntry(dayKey: dayKey, body: 'Morning 2', timestamp: t2);
    final e3 = await repo.addEntry(dayKey: dayKey, body: 'Later card', timestamp: t3);

    expect(e2.blockId, e1.blockId);
    expect(e3.blockId, isNot(e1.blockId));

    // Appending to the 9:00 AM card at 5:15 PM keeps it inside the 9:00 AM MomentBlock.
    final e4 = await repo.addEntry(
      dayKey: dayKey,
      body: 'Follow-up in morning card',
      timestamp: t4,
      targetBlockId: e1.blockId,
    );
    expect(e4.blockId, e1.blockId);

    final all = await repo.getEntriesForDay(dayKey);
    final blocks = MomentBlock.groupEntries(all);
    expect(blocks.length, 2);
    expect(blocks[0].blockId, e1.blockId);
    expect(blocks[0].entries.map((e) => e.body).toList(), [
      'Morning 1',
      'Morning 2',
      'Follow-up in morning card',
    ]);
    expect(blocks[1].blockId, e3.blockId);
  });
}
