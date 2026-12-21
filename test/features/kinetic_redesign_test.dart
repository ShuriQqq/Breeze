import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/app.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/features/calendar/calendar_screen.dart';
import 'package:breeze/features/hub/hub_screen.dart';
import 'package:breeze/features/hub/widgets/memory_cards_section.dart';
import 'package:breeze/features/hub/widgets/streak_hero_card.dart';
import 'package:breeze/features/hub/widgets/today_cta_card.dart';
import 'package:breeze/features/stats/stats_screen.dart';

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

  Widget buildApp({DateTime? initialDate}) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        breezeDatabaseProvider.overrideWithValue(db),
      ],
      child: BreezeApp(initialDate: initialDate),
    );
  }

  testWidgets('PipMascot renders all 9 moods and responds to tap spring hop',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: BreezeTheme.build(
          palette: BreezePaletteId.sakuraWind,
          brightness: Brightness.light,
        ),
        home: Scaffold(
          body: Wrap(
            children: PipMood.values
                .map(
                  (m) => PipMascot(
                    key: ValueKey('pip_${m.name}'),
                    size: 52,
                    mood: m,
                    onTap: m == PipMood.breezy ? () => tapped = true : null,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(PipMascot), findsNWidgets(PipMood.values.length));

    await tester.tap(find.byKey(const ValueKey('pip_breezy')));
    await tester.pump(const Duration(milliseconds: 180));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adaptive desktop 1280x800 renders Pip rail + Bento Hub, Calendar split & Stats Bento',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);
    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: dayKey,
        body: 'Crisp Hokkaido morning wind on the desktop sanctuary #breeze',
        timestamp: DateTime(today.year, today.month, today.day, 9, 15),
      );
      await repo.setDayMood(dayKey, WeatherMood.breezy);
    });

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byType(StreakHeroCard));

    // Desktop rail renders Pip + Breeze label + 3 destinations + Write.
    expect(find.byType(HubScreen), findsOneWidget);
    expect(find.text('Breeze'), findsOneWidget);
    expect(find.text('Write'), findsWidgets);
    expect(find.byType(PipMascot), findsWidgets);
    expect(tester.takeException(), isNull);

    // Switch to Calendar split-pane.
    await tester.tap(find.byTooltip('Calendar'));
    await pumpForDb(tester, waitFor: find.byType(CalendarScreen));
    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch to Stats Bento.
    await tester.tap(find.byTooltip('Stats'));
    await pumpForDb(tester, waitFor: find.byType(StatsScreen));
    expect(find.byType(StatsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    await finishTest(tester);
  });

  testWidgets('Theme toggle integrity: light <-> dark & all palettes adapt rendered ink cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byType(StreakHeroCard));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HubScreen)),
    );

    container.read(themeSettingsProvider.notifier).setThemeMode(ThemeMode.light);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final greetingFinder = find.text(greetingForTime(DateTime.now()));
    final lightGreeting = tester.renderObject<RenderParagraph>(greetingFinder);
    final lightColor = lightGreeting.text.style!.color!;

    container.read(themeSettingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final darkGreeting = tester.renderObject<RenderParagraph>(greetingFinder);
    final darkColor = darkGreeting.text.style!.color!;

    expect(darkColor, isNot(equals(lightColor)));
    expect(lightColor.computeLuminance(), lessThan(0.25));
    expect(darkColor.computeLuminance(), greaterThan(0.75));

    // Cycle every curated palette in dark & light without exceptions.
    for (final palette in BreezePaletteId.values) {
      container.read(themeSettingsProvider.notifier).setPalette(palette);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    }

    // Verify automated accessibility labeled tap-target guideline on Hub.
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();

    await finishTest(tester);
  });

  test('greetingForTime returns special greetings across the day', () {
    expect(greetingForTime(DateTime(2026, 12, 20, 0, 0)), 'Midnight breeze');
    expect(greetingForTime(DateTime(2026, 12, 20, 0, 45)), 'Midnight breeze');
    expect(greetingForTime(DateTime(2026, 12, 20, 2, 30)), 'Late night');
    expect(greetingForTime(DateTime(2026, 12, 20, 5, 30)), 'Early bird');
    expect(greetingForTime(DateTime(2026, 12, 20, 9, 0)), 'Good morning');
    expect(greetingForTime(DateTime(2026, 12, 20, 14, 0)), 'Good afternoon');
    expect(greetingForTime(DateTime(2026, 12, 20, 19, 0)), 'Good evening');
    expect(greetingForTime(DateTime(2026, 12, 20, 22, 30)), 'Quiet night');
  });

  testWidgets('Bento Hub uses distinct 12px-gapped cards, tall Hero, equal Bento row & centered dock',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byType(StreakHeroCard));

    final greetingRect = tester.getRect(
      find.text(greetingForTime(DateTime.now())),
    );
    final searchRect = tester.getRect(find.byTooltip('Search entries'));
    expect(searchRect.left - greetingRect.right, greaterThanOrEqualTo(10.0));

    final heroRect = tester.getRect(find.byType(TodayCtaCard));
    expect(heroRect.height, greaterThanOrEqualTo(220.0));

    final streakRect = tester.getRect(find.byType(StreakHeroCard));
    final breezeBackRect = tester.getRect(find.byType(BreezeBackGridCell));
    final writeTextFinder = find.text('Write');
    expect(writeTextFinder, findsOneWidget);
    final writeFinder = find
        .ancestor(
          of: writeTextFinder,
          matching: find.byType(BreezePressable),
        )
        .first;
    final writeRect = tester.getRect(writeFinder);

    // 12px vertical gap below Hero, 12px horizontal gap between columns, 12px between stacked right tiles.
    expect((streakRect.top - heroRect.bottom - 12.0).abs(), lessThan(1.5));
    expect((breezeBackRect.left - streakRect.right - 12.0).abs(), lessThan(1.5));
    expect((writeRect.top - breezeBackRect.bottom - 12.0).abs(), lessThan(1.5));

    // Equal total height and 50/50 column width.
    expect((streakRect.width - breezeBackRect.width).abs(), lessThan(2.0));
    expect((streakRect.height - (writeRect.bottom - breezeBackRect.top)).abs(), lessThan(1.5));

    // Right column proportions: ~58% Breeze Back, ~42% Write (excluding 12px gap).
    final splitHeight = breezeBackRect.height + writeRect.height;
    expect(breezeBackRect.height / splitHeight, closeTo(0.58, 0.04));
    expect(writeRect.height / splitHeight, closeTo(0.42, 0.04));

    // Gestalt proximity: "day streak" sits closer to the numeral than to "active days".
    final streakNumFinder = find.descendant(
      of: find.byType(StreakHeroCard),
      matching: find.byType(BreezeRollingNumber),
    );
    final streakNumRect = tester.getRect(streakNumFinder);
    final dayStreakRect = tester.getRect(find.text('day streak'));
    final activeLabelRect = tester.getRect(
      find.descendant(
        of: find.byType(StreakHeroCard),
        matching: find.text('Start today'),
      ),
    );
    expect(
      dayStreakRect.top - streakNumRect.bottom,
      lessThan(activeLabelRect.top - dayStreakRect.bottom),
    );

    // Centered floating pill on Today tab (equal left/right margins from screen edges).
    final todayTabRect = tester.getRect(find.byTooltip('Today'));
    final statsTabRect = tester.getRect(find.byTooltip('Stats'));
    final leftEdge = todayTabRect.left;
    final rightGap = 360.0 - statsTabRect.right;
    expect((leftEdge - rightGap).abs(), lessThan(4.0));
    expect(tester.takeException(), isNull);

    await finishTest(tester);
  });

  testWidgets('Budget 320x568 phone viewport renders Hub without RenderFlex overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await pumpForDb(tester, waitFor: find.byType(StreakHeroCard));

    expect(find.byType(HubScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    await finishTest(tester);
  });
}
