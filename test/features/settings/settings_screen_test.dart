import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/app.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/hub/hub_screen.dart';
import 'package:breeze/features/settings/settings_screen.dart';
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

  testWidgets('SettingsScreen persists launch toggle, appearance options, and fits 360x800',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          breezeDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: BreezeTheme.build(
            palette: BreezePaletteId.morningBreeze,
            brightness: Brightness.light,
          ),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text("Launch straight to Today's Stream"), findsOneWidget);
    await tester.tap(find.text("Launch straight to Today's Stream"));
    await tester.pump(const Duration(milliseconds: 100));
    expect(prefs.getBool(AppSettingsNotifier.keyLaunchToToday), isTrue);

    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(prefs.getString('breeze_theme_mode'), ThemeMode.dark.name);

    await tester.ensureVisible(find.text('Meadow'));
    await tester.tap(find.text('Meadow'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(prefs.getString('breeze_palette_id'), BreezePaletteId.meadow.name);

    final reduceTile = find.widgetWithText(SwitchListTile, 'Reduce motion');
    await tester.ensureVisible(reduceTile);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(reduceTile);
    await tester.pump(const Duration(milliseconds: 100));
    expect(prefs.getBool('breeze_reduce_motion'), isTrue);

    final mdTile = find.text('Export Readable Markdown (.zip)');
    await tester.ensureVisible(mdTile);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Export Breeze Backup (.breeze.zip)'), findsOneWidget);
    expect(find.text('Import Breeze Backup (.breeze.zip)'), findsOneWidget);
    expect(find.text('Export Readable Markdown (.zip)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await finishWidgetTest(tester);
  });

  testWidgets('Launch straight to Today opens StreamScreen on startup and pops back to Hub',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppSettingsNotifier.keyLaunchToToday: true,
    });
    prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          breezeDatabaseProvider.overrideWithValue(db),
        ],
        child: const BreezeApp(),
      ),
    );
    await pumpForDb(tester, waitFor: find.byType(StreamScreen));

    expect(find.byType(StreamScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await pumpForDb(tester, waitFor: find.byType(HubScreen));
    expect(find.byType(StreamScreen), findsNothing);
    expect(find.byType(HubScreen), findsOneWidget);

    await finishWidgetTest(tester);
  });
}
