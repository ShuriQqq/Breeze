import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/app.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/repositories/hub_repository.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/features/stream/stream_screen.dart';
import 'package:breeze/features/timeline/timeline_screen.dart';

Future<void> pumpForDb(WidgetTester tester, {Finder? waitFor}) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (waitFor != null && waitFor.evaluate().isNotEmpty) {
      break;
    }
  }
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 40)),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> finishTest(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
  PaintingBinding.instance.imageCache.clear();
}

void main() {
  late BreezeDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = await BreezeDatabase.openInMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        breezeDatabaseProvider.overrideWithValue(db),
      ],
      child: const BreezeApp(),
    );
  }

  test('HubRepository.getTimelinePage paginates 30-day chunks and applies filters',
      () async {
    final journalRepo = JournalRepository(database: db);
    final hubRepo = HubRepository(database: db);
    final anchor = DateTime(2026, 5, 15);

    for (var i = 0; i < 35; i++) {
      final date = DateTime(anchor.year, anchor.month, anchor.day - i);
      final key = DateKeyUtils.toDayKey(date);
      await journalRepo.addEntry(
        dayKey: key,
        body: 'Morning thought for day $i',
        timestamp: DateTime(date.year, date.month, date.day, 8, 0),
      );
      if (i == 0) {
        // Add a second distinct moment (> 10 min later) on the newest day.
        await journalRepo.addEntry(
          dayKey: key,
          body: 'Evening wind reflection',
          timestamp: DateTime(date.year, date.month, date.day, 20, 30),
        );
      }
      if (i % 5 == 0) {
        await journalRepo.setDayMood(key, WeatherMood.sunny);
      } else if (i % 5 == 1) {
        await journalRepo.setDayMood(key, WeatherMood.rainy);
      }
      if (i % 3 == 0) {
        await journalRepo.setDayCompleted(key, true);
      }
      if (i % 4 == 0) {
        await journalRepo.setDayBanner(key, 'banners/day_$i.jpg');
      }
    }

    final page1 = await hubRepo.getTimelinePage(limit: 30, offset: 0);
    expect(page1.items.length, 30);
    expect(page1.hasMore, isTrue);
    expect(page1.totalMatchingDays, 35);
    expect(page1.items.first.day.dayKey, '2026-05-15');
    expect(page1.items.first.momentCount, 2);
    expect(page1.items.first.day.entryCount, 2);
    expect(page1.earliestDayKey, '2026-04-11');

    final page2 = await hubRepo.getTimelinePage(limit: 30, offset: 30);
    expect(page2.items.length, 5);
    expect(page2.hasMore, isFalse);
    expect(page2.items.last.day.dayKey, '2026-04-11');

    // Covers filter (indices 0, 4, 8, 12, 16, 20, 24, 28, 32 -> 9 days)
    final covers = await hubRepo.getTimelinePage(
      filter: const TimelineFilter(onlyCovers: true),
    );
    expect(covers.totalMatchingDays, 9);
    expect(covers.items.every((p) => (p.day.bannerPath ?? '').isNotEmpty), isTrue);

    // Completed filter (indices 0, 3, 6, ..., 33 -> 12 days)
    final done = await hubRepo.getTimelinePage(
      filter: const TimelineFilter(onlyCompleted: true),
    );
    expect(done.totalMatchingDays, 12);
    expect(done.items.every((p) => p.day.isCompleted), isTrue);

    // Mood filter (sunny: 0, 5, 10, 15, 20, 25, 30 -> 7 days)
    final sunny = await hubRepo.getTimelinePage(
      filter: const TimelineFilter(mood: WeatherMood.sunny),
    );
    expect(sunny.totalMatchingDays, 7);
    expect(sunny.items.every((p) => p.day.mood == WeatherMood.sunny), isTrue);

    // Month jump filter: April 2026 (2026-04-30 down to 2026-04-11 -> 20 days)
    final april = await hubRepo.getTimelinePage(
      filter: const TimelineFilter(jumpYear: 2026, jumpMonth: 4),
    );
    expect(april.totalMatchingDays, 20);
    expect(april.items.first.day.dayKey, '2026-04-30');
    expect(april.items.last.day.dayKey, '2026-04-11');
  });

  testWidgets(
      'Mobile 360x800 @ 1.25x scale: tapping Pip on Home opens Timeline with zero overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = JournalRepository(database: db);
    final now = DateTime.now();
    final todayKey = DateKeyUtils.toDayKey(now);
    final prevMonthDate = DateTime(now.year, now.month - 1, 14);
    final prevMonthKey = DateKeyUtils.toDayKey(prevMonthDate);

    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: todayKey,
        body: 'Warm breeze across the balcony this morning',
        timestamp: DateTime(now.year, now.month, now.day, 8, 15),
      );
      await repo.addEntry(
        dayKey: todayKey,
        body: 'Afternoon tea while watching sparrows',
        timestamp: DateTime(now.year, now.month, now.day, 15, 40),
      );
      await repo.setDayMood(todayKey, WeatherMood.breezy);
      await repo.setDayCompleted(todayKey, true);

      await repo.addEntry(
        dayKey: prevMonthKey,
        body: 'Quiet overcast walk before dusk',
        timestamp: DateTime(
          prevMonthDate.year,
          prevMonthDate.month,
          prevMonthDate.day,
          17,
          20,
        ),
      );
      await repo.setDayMood(prevMonthKey, WeatherMood.cloudy);
    });

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byTooltip('Open timeline'));

    expect(find.byTooltip('Open timeline'), findsOneWidget);
    await tester.tap(find.byTooltip('Open timeline'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.text('Where your breeze began'));

    expect(find.byType(TimelineScreen), findsOneWidget);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('2 moments · 2 thoughts'), findsOneWidget);
    expect(find.text('1 moment · 1 thought'), findsOneWidget);
    expect(find.text('Done'), findsWidgets);
    expect(find.text('Where your breeze began'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await finishTest(tester);
  });

  testWidgets(
      'Desktop 1280x800: Pip rail opens Timeline, filters work, and tapping a card opens StreamScreen',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = JournalRepository(database: db);
    final day1 = DateTime(2026, 11, 10);
    final day2 = DateTime(2026, 11, 9);
    final key1 = DateKeyUtils.toDayKey(day1);
    final key2 = DateKeyUtils.toDayKey(day2);

    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: key1,
        body: 'Completed sunlit day entry',
        timestamp: DateTime(2026, 11, 10, 9, 0),
      );
      await repo.setDayCompleted(key1, true);
      await repo.setDayMood(key1, WeatherMood.sunny);

      await repo.addEntry(
        dayKey: key2,
        body: 'Unfinished quiet rainy entry',
        timestamp: DateTime(2026, 11, 9, 10, 0),
      );
      await repo.setDayMood(key2, WeatherMood.rainy);
    });

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byTooltip('Open timeline'));

    await tester.tap(find.byTooltip('Open timeline'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.text('Completed sunlit day entry'));

    expect(find.text('Completed sunlit day entry'), findsOneWidget);
    expect(find.text('Unfinished quiet rainy entry'), findsOneWidget);

    // Filter by Done chip (only day1 should remain)
    await tester.tap(find.widgetWithText(FilterChip, 'Done'));
    await pumpForDb(tester);
    expect(find.text('Completed sunlit day entry'), findsOneWidget);
    expect(find.text('Unfinished quiet rainy entry'), findsNothing);

    // Tapping the day card opens StreamScreen for November 10
    await tester.tap(find.text('Completed sunlit day entry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.byType(StreamScreen));

    expect(find.byType(StreamScreen), findsOneWidget);
    expect(find.text('November 10'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await finishTest(tester);
  });

  testWidgets('TimelineScreen satisfies Flutter accessibility guidelines',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = JournalRepository(database: db);
    final key = DateKeyUtils.toDayKey(DateTime(2026, 12, 16));
    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: key,
        body: 'Testing semantics and tap targets on timeline postcard',
        timestamp: DateTime(2026, 12, 16, 11, 0),
      );
      await repo.setDayMood(key, WeatherMood.calm);
      await repo.setDayCompleted(key, true);
    });

    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            breezeDatabaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(home: TimelineScreen()),
        ),
      );
      await pumpForDb(tester, waitFor: find.text('Where your breeze began'));

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      semantics.dispose();
    }

    await finishTest(tester);
  });
}
