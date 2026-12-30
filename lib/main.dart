import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/app.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/system/breeze_system_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final results = await Future.wait<Object>([
    getApplicationDocumentsDirectory(),
    SharedPreferences.getInstance(),
    BreezeSystemService.checkInitialLaunchToToday(),
  ]);
  final docsDir = results[0] as Directory;
  final prefs = results[1] as SharedPreferences;
  final launchedToToday = results[2] as bool;
  final database = await BreezeDatabase.openFile(
    p.join(docsDir.path, 'breeze.sqlite'),
  );
  final mediaStorage = MediaStorageService(baseDirectory: docsDir);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        breezeDatabaseProvider.overrideWithValue(database),
        mediaStorageProvider.overrideWithValue(mediaStorage),
        initialLaunchToTodayProvider.overrideWithValue(launchedToToday),
      ],
      child: const BreezeApp(),
    ),
  );
}
