import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/hub_repository.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/data/repositories/search_repository.dart';

void main() {
  late BreezeDatabase db;
  late JournalRepository journalRepo;
  late HubRepository hubRepo;
  late SearchRepository searchRepo;

  setUp(() async {
    db = await BreezeDatabase.openInMemory();
    journalRepo = JournalRepository(database: db);
    hubRepo = HubRepository(database: db, random: math.Random(7));
    searchRepo = SearchRepository(database: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('computes current streak alive via yesterday, broken streak, and longest streak', () async {
    final now = DateTime(2026, 12, 16, 9, 0);

    // Historical 4-day streak in October 2026.
    for (var d = 10; d <= 13; d++) {
      await journalRepo.addEntry(
        dayKey: '2026-10-$d',
        body: 'October day $d',
        timestamp: DateTime(2026, 10, d, 8, 0),
      );
    }

    // Active 2 days ending yesterday (Dec 14 & Dec 15) — today not logged yet.
    await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: 'Dec 14',
      timestamp: DateTime(2026, 12, 14, 10, 0),
    );
    await journalRepo.addEntry(
      dayKey: '2026-12-15',
      body: 'Dec 15',
      timestamp: DateTime(2026, 12, 15, 10, 0),
    );
    await journalRepo.setDayCompleted('2026-12-15', true);

    final summary1 = await hubRepo.getStreakSummary(now);
    expect(summary1.currentStreak, 2);
    expect(summary1.longestStreak, 4);
    expect(summary1.totalActiveDays, 6);
    expect(summary1.weekDays.length, 7);
    expect(summary1.weekDays[0].dayKey, '2026-12-14'); // Monday
    expect(summary1.weekDays[1].isCompleted, isTrue); // Tuesday Dec 15

    // Adding today extends current streak to 3.
    await journalRepo.addEntry(
      dayKey: '2026-12-16',
      body: 'Dec 16',
      timestamp: now,
    );
    final summary2 = await hubRepo.getStreakSummary(now);
    expect(summary2.currentStreak, 3);

    // Checking 2 days in the future without entries yields broken streak 0.
    final future = DateTime(2026, 12, 18, 9, 0);
    final summary3 = await hubRepo.getStreakSummary(future);
    expect(summary3.currentStreak, 0);
    expect(summary3.longestStreak, 4);
  });

  test('returns On This Day memories from prior years and avoids repeat random picks', () async {
    final now = DateTime(2026, 12, 16, 9, 0);
    await journalRepo.addEntry(
      dayKey: '2024-12-16',
      body: 'Two years ago memory',
      timestamp: DateTime(2024, 12, 16, 8, 0),
    );
    await journalRepo.addEntry(
      dayKey: '2025-12-16',
      body: 'One year ago memory',
      timestamp: DateTime(2025, 12, 16, 8, 0),
    );
    await journalRepo.addEntry(
      dayKey: '2026-12-16',
      body: 'Today should not appear in On This Day',
      timestamp: now,
    );

    final memories = await hubRepo.getOnThisDayMemories(now);
    expect(memories.map((m) => m.day.dayKey).toList(), ['2025-12-16', '2024-12-16']);

    final pick1 = await hubRepo.pickRandomPastDayKey(
      now: now,
      excludeDayKey: '2025-12-16',
    );
    expect(pick1, '2024-12-16');
  });

  test('500-day dataset FTS5 search and composable filters execute cleanly and accurately', () async {
    final base = DateTime(2025, 8, 1);
    await db.transaction((txn) async {
      for (var i = 0; i < 500; i++) {
        final date = DateTime(base.year, base.month, base.day + i);
        final dayKey = DateKeyUtils.toDayKey(date);
        final entryId = 'e_$i';
        final ts = date.add(const Duration(hours: 9)).millisecondsSinceEpoch;
        final isSpecial = i == 42 || i == 420;
        final body = isSpecial
            ? 'Spotted a bright kingfisher by the river #nature'
            : 'Routine reflection number $i on quiet morning tea';

        await txn.rawInsert(
          'INSERT INTO journal_days (day_key, mood, is_completed, entry_count, word_count, updated_at) VALUES (?, ?, 1, 1, 8, ?)',
          [dayKey, i == 420 ? 'sunny' : null, ts],
        );
        await txn.rawInsert(
          'INSERT INTO journal_entries (id, day_key, block_id, body, word_count, is_starred, has_media, created_at, updated_at) VALUES (?, ?, ?, ?, 8, ?, ?, ?, ?)',
          [entryId, dayKey, entryId, body, i == 420 ? 1 : 0, i == 42 ? 1 : 0, ts, ts],
        );
        if (isSpecial) {
          await txn.rawInsert(
            'INSERT INTO entry_tags (entry_id, tag) VALUES (?, ?)',
            [entryId, 'nature'],
          );
        }
        if (db.ftsMode != FtsMode.none) {
          await txn.rawInsert(
            'INSERT INTO entries_fts (entry_id, day_key, body) VALUES (?, ?, ?)',
            [entryId, dayKey, body],
          );
        }
      }
    });

    final sw = Stopwatch()..start();
    final hitsAll = await searchRepo.search(
      const SearchFilter(query: 'kingfisher', sortOrder: SearchSortOrder.newest),
      now: DateTime(2026, 12, 16),
    );
    sw.stop();

    expect(hitsAll.length, 2);
    expect(hitsAll.first.entry.id, 'e_420');
    expect(sw.elapsedMilliseconds, lessThan(1000));

    final starredSunnyTag = await searchRepo.search(
      const SearchFilter(
        query: 'kingfisher',
        onlyStarred: true,
        mood: WeatherMood.sunny,
        tag: 'nature',
      ),
      now: DateTime(2026, 12, 16),
    );
    expect(starredSunnyTag.length, 1);
    expect(starredSunnyTag.single.entry.id, 'e_420');

    final photosOnly = await searchRepo.search(
      const SearchFilter(onlyPhotos: true, sortOrder: SearchSortOrder.oldest),
      now: DateTime(2026, 12, 16),
    );
    expect(photosOnly.length, 1);
    expect(photosOnly.single.entry.id, 'e_42');
  });
}
