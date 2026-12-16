import 'package:flutter_test/flutter_test.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/models/stats_models.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/data/repositories/stats_repository.dart';

void main() {
  late BreezeDatabase db;
  late JournalRepository journalRepo;
  late StatsRepository statsRepo;

  setUp(() async {
    db = await BreezeDatabase.openInMemory();
    journalRepo = JournalRepository(database: db);
    statsRepo = StatsRepository(database: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('empty database returns zero metrics, 52 heatmap weeks, 8 weekly and 6 monthly points', () async {
    final now = DateTime(2026, 12, 16, 10, 0);
    final snap = await statsRepo.getStatsSnapshot(now);

    expect(snap.currentStreak, 0);
    expect(snap.longestStreak, 0);
    expect(snap.totalActiveDays, 0);
    expect(snap.completedDays, 0);
    expect(snap.completionRate, 0.0);
    expect(snap.totalEntries, 0);
    expect(snap.totalWords, 0);
    expect(snap.totalPhotos, 0);
    expect(snap.avgWordsPerActiveDay, 0.0);
    expect(snap.hasMoodData, isFalse);
    expect(snap.peakTimeBucket, isNull);
    expect(snap.timeOfDayBuckets.length, 4);
    expect(snap.heatmapWeeks.length, 52);
    expect(snap.heatmapWeeks.every((w) => w.length == 7), isTrue);
    expect(snap.weeklyTrend.length, 8);
    expect(snap.monthlyTrend.length, 6);
  });

  test('computes streaks across year and leap-year boundaries, ignoring future days', () async {
    // Leap-year 3-day streak: Feb 28, Feb 29, Mar 1 2024.
    for (final key in ['2024-02-28', '2024-02-29', '2024-03-01']) {
      await journalRepo.addEntry(
        dayKey: key,
        body: 'Leap streak day',
        timestamp: DateKeyUtils.parseDayKey(key).add(const Duration(hours: 9)),
      );
    }

    // 4-day streak crossing Dec 30 2025 -> Jan 2 2026.
    for (final key in ['2025-12-30', '2025-12-31', '2026-01-01', '2026-01-02']) {
      await journalRepo.addEntry(
        dayKey: key,
        body: 'New year streak day',
        timestamp: DateKeyUtils.parseDayKey(key).add(const Duration(hours: 8)),
      );
    }

    // Future day relative to `now` must be ignored in streak & totals.
    await journalRepo.addEntry(
      dayKey: '2026-01-05',
      body: 'Future note',
      timestamp: DateTime(2026, 1, 5, 9, 0),
    );

    // Alive via yesterday (2026-01-02) when now is 2026-01-03.
    final snapAlive = await statsRepo.getStatsSnapshot(DateTime(2026, 1, 3, 11, 0));
    expect(snapAlive.currentStreak, 4);
    expect(snapAlive.longestStreak, 4);
    expect(snapAlive.totalActiveDays, 7);

    // Broken if now is 2026-01-04 (missed 2026-01-03).
    final snapBroken = await statsRepo.getStatsSnapshot(DateTime(2026, 1, 4, 11, 0));
    expect(snapBroken.currentStreak, 0);
    expect(snapBroken.longestStreak, 4);
  });

  test('computes totals, completion rate (including 0-entry completed days), and moods', () async {
    final now = DateTime(2026, 12, 16, 18, 0);

    await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: 'Morning coffee walk',
      photos: const [
        StagedPhoto(relativePath: 'media/2026/12/p1.jpg', sizeBytes: 1024),
        StagedPhoto(relativePath: 'media/2026/12/p2.jpg', sizeBytes: 2048),
      ],
      timestamp: DateTime(2026, 12, 14, 8, 30),
    );
    await journalRepo.setDayMood('2026-12-14', WeatherMood.sunny);
    await journalRepo.setDayCompleted('2026-12-14', true);

    await journalRepo.addEntry(
      dayKey: '2026-12-15',
      body: 'Quick note before bed',
      timestamp: DateTime(2026, 12, 15, 22, 15),
    );
    await journalRepo.setDayMood('2026-12-15', WeatherMood.sunny);

    // Explicitly completed day with zero thoughts still counts as active + completed.
    await journalRepo.setDayCompleted('2026-12-16', true);
    await journalRepo.setDayMood('2026-12-16', WeatherMood.breezy);

    final snap = await statsRepo.getStatsSnapshot(now);
    expect(snap.totalActiveDays, 3);
    expect(snap.completedDays, 2);
    expect(snap.completionRate, closeTo(2 / 3, 0.0001));
    expect(snap.totalEntries, 2);
    expect(snap.totalWords, 7); // 3 + 4
    expect(snap.totalPhotos, 2);
    expect(snap.avgWordsPerActiveDay, closeTo(7 / 3, 0.0001));

    expect(snap.hasMoodData, isTrue);
    expect(snap.moodBreakdown.length, 2);
    expect(snap.moodBreakdown[0].mood, WeatherMood.sunny);
    expect(snap.moodBreakdown[0].dayCount, 2);
    expect(snap.moodBreakdown[0].share, closeTo(2 / 3, 0.0001));
    expect(snap.moodBreakdown[1].mood, WeatherMood.breezy);
    expect(snap.moodBreakdown[1].dayCount, 1);
  });

  test('maps time-of-day boundary hours accurately and supports timezone hour resolver', () async {
    final baseDay = DateTime(2026, 12, 16);
    final boundaryHours = [0, 4, 5, 11, 12, 16, 17, 21, 22, 23];

    for (final h in boundaryHours) {
      await journalRepo.addEntry(
        dayKey: '2026-12-16',
        body: 'Hour $h',
        timestamp: DateTime(baseDay.year, baseDay.month, baseDay.day, h, 45),
      );
    }

    final snap = await statsRepo.getStatsSnapshot(DateTime(2026, 12, 16, 23, 59));
    final bySlot = {
      for (final b in snap.timeOfDayBuckets) b.slot: b.entryCount,
    };
    // Morning: 5, 11 -> 2
    // Afternoon: 12, 16 -> 2
    // Evening: 17, 21 -> 2
    // Night: 0, 4, 22, 23 -> 4
    expect(bySlot[TimeOfDaySlot.morning], 2);
    expect(bySlot[TimeOfDaySlot.afternoon], 2);
    expect(bySlot[TimeOfDaySlot.evening], 2);
    expect(bySlot[TimeOfDaySlot.night], 4);
    expect(snap.peakTimeBucket?.slot, TimeOfDaySlot.night);

    // Custom localHourResolver simulating a +6h timezone shift.
    final shiftedRepo = StatsRepository(
      database: db,
      localHourResolver: (ms) =>
          (DateTime.fromMillisecondsSinceEpoch(ms).hour + 6) % 24,
    );
    final shiftedSnap =
        await shiftedRepo.getStatsSnapshot(DateTime(2026, 12, 16, 23, 59));
    final shiftedMap = {
      for (final b in shiftedSnap.timeOfDayBuckets) b.slot: b.entryCount,
    };
    // Shifted hours: [6, 10, 11, 17, 18, 22, 23, 3, 4, 5]
    // Morning (5..11): 6, 10, 11, 5 -> 4
    // Afternoon (12..16): 0
    // Evening (17..21): 17, 18 -> 2
    // Night (22..4): 22, 23, 3, 4 -> 4
    expect(shiftedMap[TimeOfDaySlot.morning], 4);
    expect(shiftedMap[TimeOfDaySlot.afternoon], 0);
    expect(shiftedMap[TimeOfDaySlot.evening], 2);
    expect(shiftedMap[TimeOfDaySlot.night], 4);
  });

  test('aligns heatmap Mon-Sun columns, marks future cells, and computes weekly/monthly trends', () async {
    // 2026-12-16 is a Wednesday (weekday == 3).
    final wednesday = DateTime(2026, 12, 16, 15, 0);

    // Add dense entry on 2026-12-14 (Monday) and lighter entry on 2026-11-10.
    await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: List.filled(110, 'word').join(' '),
      timestamp: DateTime(2026, 12, 14, 9, 0),
    );
    await journalRepo.addEntry(
      dayKey: '2026-12-14',
      body: List.filled(120, 'extra').join(' '),
      timestamp: DateTime(2026, 12, 14, 14, 0),
    );
    await journalRepo.addEntry(
      dayKey: '2026-11-10',
      body: 'Brief reflection',
      timestamp: DateTime(2026, 11, 10, 20, 0),
    );

    final snap = await statsRepo.getStatsSnapshot(wednesday, 12);
    expect(snap.heatmapWeeks.length, 12);
    final lastWeek = snap.heatmapWeeks.last;
    expect(lastWeek[0].dayKey, '2026-12-14'); // Monday
    expect(lastWeek[0].isFuture, isFalse);
    expect(lastWeek[0].intensityLevel, 4); // >= 220 words

    expect(lastWeek[2].dayKey, '2026-12-16'); // Wednesday (today)
    expect(lastWeek[2].isFuture, isFalse);

    expect(lastWeek[3].dayKey, '2026-12-17'); // Thursday (future)
    expect(lastWeek[3].isFuture, isTrue);
    expect(lastWeek[3].intensityLevel, 0);

    // Weekly trend last item covers Dec 14 - Dec 20.
    expect(snap.weeklyTrend.last.entryCount, 2);
    expect(snap.weeklyTrend.last.wordCount, 230);

    // Monthly trend last two items cover November 2026 and December 2026.
    final decPoint = snap.monthlyTrend.last;
    final novPoint = snap.monthlyTrend[snap.monthlyTrend.length - 2];
    expect(decPoint.key, '2026-12');
    expect(decPoint.entryCount, 2);
    expect(decPoint.wordCount, 230);
    expect(novPoint.key, '2026-11');
    expect(novPoint.entryCount, 1);
    expect(novPoint.wordCount, 2);
  });
}
