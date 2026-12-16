import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/app.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_logo_mark.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/features/stream/moment_detail_screen.dart';
import 'package:breeze/features/stream/stream_screen.dart';
import 'package:breeze/features/stream/widgets/day_hero_header.dart';
import 'package:breeze/features/stream/widgets/moment_card.dart';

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

  Widget buildTestApp({
    DateTime? initialDate,
    MediaStorageService? storage,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        breezeDatabaseProvider.overrideWithValue(db),
        if (storage != null) mediaStorageProvider.overrideWithValue(storage),
      ],
      child: BreezeApp(initialDate: initialDate ?? DateTime.now()),
    );
  }

  testWidgets(
      '10-min block renders 1 MomentCard; entry >10 min later renders 2 MomentCards',
      (tester) async {
    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);
    final t1 = DateTime(today.year, today.month, today.day, 9, 0);
    final t2 = DateTime(today.year, today.month, today.day, 9, 4);
    final t3 = DateTime(today.year, today.month, today.day, 9, 25);

    await tester.runAsync(() async {
      await repo.addEntry(dayKey: dayKey, body: 'First morning thought', timestamp: t1);
      await repo.addEntry(dayKey: dayKey, body: 'Second morning thought', timestamp: t2);
      await repo.addEntry(dayKey: dayKey, body: 'Mid-morning coffee', timestamp: t3);
    });

    await tester.pumpWidget(buildTestApp(initialDate: today));
    await pumpForDb(tester, waitFor: find.text('Mid-morning coffee'));

    expect(find.byType(MomentCard), findsNWidgets(2));
    expect(find.text('2 thoughts'), findsOneWidget);
    expect(find.text(DateKeyUtils.formatTimeLabel(t1)), findsOneWidget);
    expect(find.text(DateKeyUtils.formatTimeLabel(t3)), findsOneWidget);

    await finishWidgetTest(tester);
  });

  testWidgets(
      'tapping a MomentCard expands to MomentDetailScreen, appends into same card, and shrinks back',
      (tester) async {
    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);
    final t1 = DateTime(today.year, today.month, today.day, 8, 30);

    await tester.runAsync(() async {
      await repo.addEntry(dayKey: dayKey, body: 'Original morning note', timestamp: t1);
    });

    await tester.pumpWidget(buildTestApp(initialDate: today));
    await pumpForDb(tester, waitFor: find.text('Original morning note'));

    // Tap the MomentCard to expand into MomentDetailScreen.
    await tester.tap(find.byType(MomentCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Frame 0/early transition must render initialEntries without spinner or '0 thoughts'.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('0 thoughts'), findsNothing);

    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.byType(MomentDetailScreen));

    expect(find.byType(MomentDetailScreen), findsOneWidget);
    expect(find.text('Add a thought…'), findsOneWidget);

    // Append a new thought directly into this expanded card.
    await tester.enterText(
      find.widgetWithText(TextField, 'Add a thought…'),
      'Appended follow-up inside card',
    );
    await tester.pump();
    await tester.tap(find.byIcon(Symbols.arrow_upward).last);
    await pumpForDb(
      tester,
      waitFor: find.descendant(
        of: find.byType(MomentDetailScreen),
        matching: find.text('Appended follow-up inside card'),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(MomentDetailScreen),
        matching: find.text('Appended follow-up inside card'),
      ),
      findsOneWidget,
    );

    // Tap back navigation to shrink back to the MomentCard stream.
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.byType(MomentCard));

    expect(find.byType(MomentCard), findsOneWidget);
    expect(find.text('2 thoughts'), findsOneWidget);
    expect(find.text('Appended follow-up inside card'), findsOneWidget);

    await finishWidgetTest(tester);
  });

  testWidgets('tapping an inline checkbox toggles and persists in SQLite',
      (tester) async {
    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);

    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: dayKey,
        body: '- [ ] Pack rain jacket',
        timestamp: DateTime(today.year, today.month, today.day, 8, 15),
      );
    });

    await tester.pumpWidget(buildTestApp(initialDate: today));
    await pumpForDb(tester, waitFor: find.text('Pack rain jacket'));

    await tester.tap(find.text('Pack rain jacket'));
    await pumpForDb(tester);

    final entries =
        await tester.runAsync(() => repo.getEntriesForDay(dayKey)) ??
            const <JournalEntry>[];
    expect(entries.single.body, '- [x] Pack rain jacket');

    await finishWidgetTest(tester);
  });

  testWidgets('picking a weather mood updates the hero mood pill',
      (tester) async {
    final today = DateTime.now();
    await tester.pumpWidget(buildTestApp(initialDate: today));
    await pumpForDb(tester, waitFor: find.byTooltip('Set weather mood'));

    await tester.tap(find.byTooltip('Set weather mood'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Breezy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await pumpForDb(tester, waitFor: find.byTooltip('Mood: Breezy'));

    expect(find.byTooltip('Mood: Breezy'), findsOneWidget);
    expect(find.text('🍃'), findsOneWidget);

    await finishWidgetTest(tester);
  });

  testWidgets('tapping Finish completes day and shows celebration overlay',
      (tester) async {
    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final repo = JournalRepository(database: db);

    await tester.runAsync(() async {
      await repo.addEntry(dayKey: dayKey, body: 'Quiet evening tea');
    });

    await tester.pumpWidget(buildTestApp(initialDate: today));
    await pumpForDb(tester, waitFor: find.text('Quiet evening tea'));

    await tester.tap(find.text('Finish'));
    await pumpForDb(tester, waitFor: find.text('Day Complete'));

    expect(find.text('Day Complete'), findsOneWidget);
    final day = await tester.runAsync(() => repo.getDay(dayKey));
    expect(day?.isCompleted, isTrue);

    await tester.tap(find.text('Day Complete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Done'), findsOneWidget);
    expect(
      find.text('Day completed ✨ — you can still add thoughts anytime.'),
      findsOneWidget,
    );

    // Banner auto-dismisses after ~4 seconds.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('Day completed ✨ — you can still add thoughts anytime.'),
      findsNothing,
    );

    await finishWidgetTest(tester);
  });

  testWidgets('historical non-empty day opens in reading mode without autofocus',
      (tester) async {
    final past = DateTime(2025, 11, 20);
    final dayKey = DateKeyUtils.toDayKey(past);
    final repo = JournalRepository(database: db);

    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: dayKey,
        body: 'Past reflection',
        timestamp: DateTime(2025, 11, 20, 14, 0),
      );
    });

    await tester.pumpWidget(buildTestApp(initialDate: past));
    await pumpForDb(tester, waitFor: find.text('Past reflection'));

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.focusNode?.hasFocus ?? false, isFalse);

    await finishWidgetTest(tester);
  });

  testWidgets('renders unified DayHeroHeader with BreezeLogoMark and cover banner',
      (tester) async {
    final today = DateTime.now();
    final dayKey = DateKeyUtils.toDayKey(today);
    final tempDir =
        await tester.runAsync(() => Directory.systemTemp.createTemp('breeze_ui_'));
    final storage = MediaStorageService(baseDirectory: tempDir!);
    final repo = JournalRepository(database: db, mediaStorage: storage);

    await tester.runAsync(() async {
      final img = File('${tempDir.path}/cover.jpg')..writeAsBytesSync([0]);
      final staged = await storage.persistExternalFile(img, subdir: 'banners');
      await repo.setDayBanner(dayKey, staged.relativePath);
      await repo.addEntry(dayKey: dayKey, body: 'Under the daily hero');
    });

    await tester.pumpWidget(buildTestApp(initialDate: today, storage: storage));
    await pumpForDb(tester, waitFor: find.text('Under the daily hero'));

    expect(find.byType(DayHeroHeader), findsOneWidget);
    expect(find.byType(BreezeLogoMark), findsOneWidget);
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DayHeroHeader),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );

    // Cover management is tucked cleanly inside Theme & Palette sheet.
    await tester.tap(find.byTooltip('Theme & Palette'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Change or remove cover'), findsOneWidget);
    Navigator.of(tester.element(find.text('Change or remove cover'))).pop();
    await tester.pump(const Duration(milliseconds: 300));

    await finishWidgetTest(tester);
    await tester.runAsync(() async {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    });
  });

  testWidgets('narrow 360x800 phone viewport renders full date without truncation',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final sept = DateTime(2026, 9, 28);
    final dayKey = DateKeyUtils.toDayKey(sept);
    final repo = JournalRepository(database: db);
    await tester.runAsync(() async {
      await repo.addEntry(dayKey: dayKey, body: 'Morning check-in');
    });

    await tester.pumpWidget(buildTestApp(initialDate: sept));
    await pumpForDb(tester, waitFor: find.text('September 28'));

    expect(find.text('September 28'), findsOneWidget);
    final textWidget = tester.widget<Text>(find.text('September 28'));
    expect(textWidget.maxLines, 1);

    final renderParagraph = tester.renderObject(find.text('September 28'));
    // RenderParagraph exposes didExceedMaxLines dynamically.
    expect((renderParagraph as dynamic).didExceedMaxLines, isFalse);

    await finishWidgetTest(tester);
  });

  testWidgets('todayCaptureRequestProvider switches to today and focuses keyboard when StreamScreen is warm',
      (tester) async {
    final past = DateTime(2025, 11, 20);
    final pastKey = DateKeyUtils.toDayKey(past);
    final repo = JournalRepository(database: db);
    await tester.runAsync(() async {
      await repo.addEntry(
        dayKey: pastKey,
        body: 'Old entry',
        timestamp: DateTime(2025, 11, 20, 12, 0),
      );
    });

    await tester.pumpWidget(buildTestApp(initialDate: past));
    await pumpForDb(tester, waitFor: find.text('Old entry'));

    final textFieldBefore = tester.widget<TextField>(find.byType(TextField));
    expect(textFieldBefore.focusNode?.hasFocus ?? false, isFalse);

    final container =
        ProviderScope.containerOf(tester.element(find.byType(StreamScreen)));
    container.read(todayCaptureRequestProvider.notifier).state++;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    await pumpForDb(
      tester,
      waitFor: find.text(DateKeyUtils.formatHeaderDate(DateTime.now())),
    );

    expect(
      find.text(DateKeyUtils.formatHeaderDate(DateTime.now())),
      findsOneWidget,
    );
    final textFieldAfter = tester.widget<TextField>(find.byType(TextField));
    expect(textFieldAfter.focusNode?.hasFocus ?? false, isTrue);

    await finishWidgetTest(tester);
  });
}
