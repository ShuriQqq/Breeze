import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/app.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/features/calendar/calendar_screen.dart';
import 'package:breeze/features/hub/hub_screen.dart';
import 'package:breeze/features/hub/widgets/streak_hero_card.dart';
import 'package:breeze/features/hub/widgets/today_cta_card.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/shell/breeze_shell.dart';
import 'package:breeze/features/stats/stats_screen.dart';
import 'package:breeze/features/stream/moment_detail_screen.dart';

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

  Widget buildApp({DateTime? initialDate}) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        breezeDatabaseProvider.overrideWithValue(db),
      ],
      child: BreezeApp(initialDate: initialDate),
    );
  }

  testWidgets('BreezeApp opens BreezeShell Hub and navigates to Calendar & Year/Month jumper',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byType(StreakHeroCard));

    expect(find.byType(BreezeShell), findsOneWidget);
    expect(find.byType(HubScreen), findsOneWidget);
    expect(find.byType(StreakHeroCard), findsOneWidget);
    expect(find.byType(TodayCtaCard), findsOneWidget);

    await tester.tap(find.byTooltip('Calendar'));
    await pumpForDb(tester, waitFor: find.byType(CalendarScreen));
    expect(find.byType(CalendarScreen), findsOneWidget);

    // Tap month header to open Year/Month jumper sheet.
    await tester.tap(find.byIcon(Symbols.arrow_drop_down));
    await pumpForDb(tester, waitFor: find.text('Jump to month'));
    expect(find.text('Jump to month'), findsOneWidget);
    await tester.tap(find.text('Jan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Switch to Stats tab.
    await tester.tap(find.byTooltip('Stats'));
    await pumpForDb(tester, waitFor: find.byType(StatsScreen));
    expect(find.byType(StatsScreen), findsOneWidget);
    expect(find.text('Activity heatmap'), findsOneWidget);

    await finishWidgetTest(tester);
  });

  testWidgets('SearchScreen filters by keyword and jumps straight to MomentDetailScreen',
      (tester) async {
    final repo = JournalRepository(database: db);
    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: '2026-11-12',
        body: 'Finished reading Dune #book',
        timestamp: DateTime(2026, 11, 12, 20, 15),
      );
      await repo.addEntry(
        dayKey: '2026-11-13',
        body: 'Morning run in the park',
        timestamp: DateTime(2026, 11, 13, 7, 30),
      );
    });

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byTooltip('Search entries'));

    await tester.tap(find.byTooltip('Search entries'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SearchScreen), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search thoughts, moments…'),
      'Dune',
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 140)),
    );
    await pumpForDb(tester, waitFor: find.textContaining('November 12'));

    expect(find.textContaining('November 12'), findsOneWidget);
    expect(find.textContaining('November 13'), findsNothing);

    await tester.tap(find.textContaining('November 12'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await pumpForDb(tester, waitFor: find.byType(MomentDetailScreen));

    expect(find.byType(MomentDetailScreen), findsOneWidget);

    await finishWidgetTest(tester);
  });

  testWidgets('tapping an inline #tag pill in StreamScreen opens SearchScreen filtered to that tag',
      (tester) async {
    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);

    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: dayKey,
        body: 'Started a new #book this morning',
        timestamp: DateTime(today.year, today.month, today.day, 8, 0),
      );
    });

    await tester.pumpWidget(buildApp(initialDate: today));
    await pumpForDb(tester, waitFor: find.text('#book'));

    await tester.tap(find.text('#book'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.byType(SearchScreen));

    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.text('#book'), findsWidgets);

    await finishWidgetTest(tester);
  });

  testWidgets('narrow 360x800 viewport with 1.25x text scale renders Hub, Calendar, and Stats without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);
    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: dayKey,
        body: 'Morning sun and crisp breeze',
        timestamp: DateTime(today.year, today.month, today.day, 8, 30),
      );
      await repo.setDayMood(dayKey, WeatherMood.breezy);
      await repo.setDayCompleted(dayKey, true);
    });

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byType(StreakHeroCard));

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('1 active day'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Calendar'));
    await pumpForDb(tester, waitFor: find.byType(CalendarScreen));
    expect(find.text('Calendar'), findsWidgets);
    expect(find.text('Open'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Stats'));
    await pumpForDb(tester, waitFor: find.text('Activity heatmap'));
    expect(find.text('Stats'), findsWidgets);
    expect(tester.takeException(), isNull);

    await finishWidgetTest(tester);
  });
}
