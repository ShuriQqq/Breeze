import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/models/stats_models.dart';
import 'package:breeze/data/repositories/hub_repository.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/data/repositories/search_repository.dart';
import 'package:breeze/data/repositories/stats_repository.dart';

/// Persisted appearance and motion settings for Breeze.
@immutable
class BreezeThemeSettings {
  const BreezeThemeSettings({
    this.paletteId = BreezePaletteId.morningBreeze,
    this.themeMode = ThemeMode.system,
    this.reduceMotion = false,
  });

  final BreezePaletteId paletteId;
  final ThemeMode themeMode;
  final bool reduceMotion;

  BreezeThemeSettings copyWith({
    BreezePaletteId? paletteId,
    ThemeMode? themeMode,
    bool? reduceMotion,
  }) {
    return BreezeThemeSettings(
      paletteId: paletteId ?? this.paletteId,
      themeMode: themeMode ?? this.themeMode,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }
}

class ThemeSettingsNotifier extends StateNotifier<BreezeThemeSettings> {
  ThemeSettingsNotifier(this._prefs) : super(_load(_prefs));

  static const _keyPalette = 'breeze_palette_id';
  static const _keyThemeMode = 'breeze_theme_mode';
  static const _keyReduceMotion = 'breeze_reduce_motion';

  final SharedPreferences _prefs;

  static BreezeThemeSettings _load(SharedPreferences prefs) {
    final palette = BreezePaletteId.fromStorage(prefs.getString(_keyPalette));
    final modeStr = prefs.getString(_keyThemeMode);
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => ThemeMode.system,
    );
    final reduce = prefs.getBool(_keyReduceMotion) ?? false;
    return BreezeThemeSettings(
      paletteId: palette,
      themeMode: mode,
      reduceMotion: reduce,
    );
  }

  Future<void> setPalette(BreezePaletteId palette) async {
    state = state.copyWith(paletteId: palette);
    await _prefs.setString(_keyPalette, palette.name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_keyThemeMode, mode.name);
  }

  Future<void> setReduceMotion(bool reduce) async {
    state = state.copyWith(reduceMotion: reduce);
    await _prefs.setBool(_keyReduceMotion, reduce);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final breezeDatabaseProvider = Provider<BreezeDatabase>((ref) {
  throw UnimplementedError('breezeDatabaseProvider must be overridden');
});

final mediaStorageProvider = Provider<MediaStorageService?>((ref) {
  return null;
});

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return JournalRepository(
    database: ref.watch(breezeDatabaseProvider),
    mediaStorage: ref.watch(mediaStorageProvider),
  );
});

final themeSettingsProvider =
    StateNotifierProvider<ThemeSettingsNotifier, BreezeThemeSettings>((ref) {
  return ThemeSettingsNotifier(ref.watch(sharedPreferencesProvider));
});

final dayStreamProvider =
    StreamProvider.autoDispose.family<JournalDay?, String>((ref, dayKey) {
  return ref.watch(journalRepositoryProvider).watchDay(dayKey);
});

final dayEntriesStreamProvider =
    StreamProvider.autoDispose.family<List<JournalEntry>, String>((ref, dayKey) {
  return ref.watch(journalRepositoryProvider).watchEntriesForDay(dayKey);
});

final blockEntriesStreamProvider = StreamProvider.autoDispose
    .family<List<JournalEntry>, ({String dayKey, String blockId})>((ref, args) {
  return ref
      .watch(journalRepositoryProvider)
      .watchEntriesForBlock(args.dayKey, args.blockId);
});

final hubRepositoryProvider = Provider<HubRepository>((ref) {
  return HubRepository(database: ref.watch(breezeDatabaseProvider));
});

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepository(database: ref.watch(breezeDatabaseProvider));
});

final streakSummaryProvider = StreamProvider.autoDispose<StreakSummary>((ref) {
  return ref.watch(hubRepositoryProvider).watchStreakSummary();
});

final recentDaysProvider =
    StreamProvider.autoDispose.family<List<DayPreview>, String?>((
  ref,
  excludeDayKey,
) {
  return ref
      .watch(hubRepositoryProvider)
      .watchRecentDays(limit: 8, excludeDayKey: excludeDayKey);
});

final onThisDayProvider =
    StreamProvider.autoDispose<List<DayPreview>>((ref) {
  return ref.watch(hubRepositoryProvider).watchOnThisDayMemories();
});

final allTagsProvider = StreamProvider.autoDispose<List<String>>((ref) {
  return ref.watch(searchRepositoryProvider).watchAllTags();
});

final monthDaysProvider = StreamProvider.autoDispose
    .family<Map<String, JournalDay>, ({int year, int month})>((ref, args) {
  return ref.watch(hubRepositoryProvider).watchDaysInMonth(args.year, args.month);
});

final dayPreviewProvider =
    StreamProvider.autoDispose.family<DayPreview?, String>((ref, dayKey) {
  return ref.watch(hubRepositoryProvider).watchDayPreview(dayKey);
});

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  return StatsRepository(database: ref.watch(breezeDatabaseProvider));
});

final statsSnapshotProvider =
    StreamProvider.autoDispose<JournalStatsSnapshot>((ref) {
  return ref.watch(statsRepositoryProvider).watchStatsSnapshot();
});
