import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/features/stats/stats_screen.dart';
import 'package:breeze/features/stats/widgets/mood_breakdown_card.dart';
import 'package:breeze/features/stream/stream_screen.dart';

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

Future<void> finishWidgetTest(WidgetTester tester) async {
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

  Widget buildStatsApp() {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        breezeDatabaseProvider.overrideWithValue(db),
      ],
      child: MaterialApp(
        theme: BreezeTheme.build(
          palette: BreezePaletteId.morningBreeze,
          brightness: Brightness.light,
        ),
        home: const Scaffold(body: SafeArea(child: StatsScreen())),
      ),
    );
  }

  testWidgets('empty StatsScreen renders cleanly on 360x800 without MoodBreakdownCard',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildStatsApp());
    await pumpForDb(tester, waitFor: find.text('Your rhythm starts with a single thought'));

    expect(find.byType(StatsScreen), findsOneWidget);
    expect(find.text('Your rhythm starts with a single thought'), findsOneWidget);
    expect(find.text('Activity heatmap'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Writing trend'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('When you write'), findsOneWidget);
    expect(find.byType(MoodBreakdownCard), findsNothing);
    expect(tester.takeException(), isNull);

    await finishWidgetTest(tester);
  });

  testWidgets('seeded StatsScreen displays metrics, toggles trend, and opens day from heatmap',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final todayKey = DateKeyUtils.toDayKey(today);
    final yesterdayKey = DateKeyUtils.toDayKey(yesterday);

    final repo = JournalRepository(database: db);
    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: yesterdayKey,
        body: 'Quiet evening sketch in the park',
        timestamp: DateTime(yesterday.year, yesterday.month, yesterday.day, 19, 10),
      );
      await repo.setDayMood(yesterdayKey, WeatherMood.calm);
      await repo.setDayCompleted(yesterdayKey, true);

      await repo.addEntry(
        dayKey: todayKey,
        body: 'Fresh morning breeze and bright tea',
        timestamp: DateTime(today.year, today.month, today.day, 19, 45),
      );
      await repo.setDayMood(todayKey, WeatherMood.sunny);
    });

    await tester.pumpWidget(buildStatsApp());
    await pumpForDb(tester, waitFor: find.text('2 days'));

    expect(find.text('2 days'), findsWidgets);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('1 of 2 done'), findsOneWidget);

    // Scroll down to WritingTrendCard, TimeOfDayRhythmCard, and MoodBreakdownCard.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -550));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Peak · Evening'), findsOneWidget);
    expect(find.byType(MoodBreakdownCard), findsOneWidget);
    expect(find.text('Mood distribution'), findsOneWidget);

    await tester.tap(find.text('Monthly'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Words'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    // Scroll back up to heatmap and tap yesterday's cell then Open.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 420));
    await tester.pump(const Duration(milliseconds: 200));

    final gridFinder = find.byKey(const ValueKey('heatmap_grid'));
    await tester.ensureVisible(gridFinder);
    await tester.pump(const Duration(milliseconds: 100));
    final gridTopLeft = tester.getTopLeft(gridFinder);
    // Yesterday sits in the last week column (index 51) if today isn't Monday,
    // or the previous week column (index 50) if today is Monday.
    const step = 17.5; // 14.0 cellSize + 3.5 cellGap
    final weekIdx = yesterday.isBefore(
      DateTime(today.year, today.month, today.day - (today.weekday - 1)),
    )
        ? 50
        : 51;
    final dayIdx = yesterday.weekday - 1;
    await tester.tapAt(
      gridTopLeft + Offset(weekIdx * step + 7.0, dayIdx * step + 7.0),
    );
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.textContaining('1 thought · 6 words'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.byType(StreamScreen));
    expect(find.byType(StreamScreen), findsOneWidget);

    await finishWidgetTest(tester);
  });
}
