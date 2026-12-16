import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_palette.dart';

/// Five optional weather-themed daily moods for Breeze.
enum WeatherMood {
  sunny('sunny', 'Sunny', '☀️'),
  breezy('breezy', 'Breezy', '🍃'),
  calm('calm', 'Calm', '🌤️'),
  cloudy('cloudy', 'Cloudy', '☁️'),
  rainy('rainy', 'Rainy', '🌧️');

  const WeatherMood(this.storageKey, this.label, this.emoji);

  final String storageKey;
  final String label;
  final String emoji;

  Color color(BreezeColors colors) {
    return switch (this) {
      WeatherMood.sunny => colors.moodSunny,
      WeatherMood.breezy => colors.moodBreezy,
      WeatherMood.calm => colors.moodCalm,
      WeatherMood.cloudy => colors.moodCloudy,
      WeatherMood.rainy => colors.moodRainy,
    };
  }

  static WeatherMood? fromStorage(String? value) {
    if (value == null) return null;
    for (final mood in WeatherMood.values) {
      if (mood.storageKey == value) return mood;
    }
    return null;
  }
}

/// Summary metadata for one calendar day in `journal_days`.
@immutable
class JournalDay {
  const JournalDay({
    required this.dayKey,
    this.mood,
    this.bannerPath,
    required this.isCompleted,
    this.completedAt,
    required this.entryCount,
    required this.wordCount,
    required this.updatedAt,
  });

  final String dayKey;
  final WeatherMood? mood;
  final String? bannerPath;
  final bool isCompleted;
  final DateTime? completedAt;
  final int entryCount;
  final int wordCount;
  final DateTime updatedAt;
}

/// A local compressed photo attached to a [JournalEntry].
@immutable
class EntryMedia {
  const EntryMedia({
    required this.id,
    required this.entryId,
    required this.dayKey,
    required this.relativePath,
    this.width,
    this.height,
    required this.sizeBytes,
    required this.sortOrder,
    required this.createdAt,
  });

  final String id;
  final String entryId;
  final String dayKey;
  final String relativePath;
  final int? width;
  final int? height;
  final int sizeBytes;
  final int sortOrder;
  final DateTime createdAt;
}

/// A photo picked & compressed locally before an entry is submitted.
@immutable
class StagedPhoto {
  const StagedPhoto({
    required this.relativePath,
    required this.sizeBytes,
    this.width,
    this.height,
  });

  final String relativePath;
  final int sizeBytes;
  final int? width;
  final int? height;
}

/// An individual journal thought stored in `journal_entries`.
@immutable
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.dayKey,
    required this.blockId,
    required this.body,
    required this.wordCount,
    required this.isStarred,
    required this.hasMedia,
    required this.createdAt,
    required this.updatedAt,
    this.media = const [],
    this.tags = const [],
  });

  final String id;
  final String dayKey;
  final String blockId;
  final String body;
  final int wordCount;
  final bool isStarred;
  final bool hasMedia;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<EntryMedia> media;
  final List<String> tags;
}

/// A 10-minute capture cluster rendered as a single expandable Moment Card.
@immutable
class MomentBlock {
  const MomentBlock({
    required this.blockId,
    required this.dayKey,
    required this.startedAt,
    required this.lastActivityAt,
    required this.entries,
  });

  final String blockId;
  final String dayKey;
  final DateTime startedAt;
  final DateTime lastActivityAt;
  final List<JournalEntry> entries;

  bool get hasStarred => entries.any((e) => e.isStarred);

  int get entryCount => entries.length;

  List<EntryMedia> get allMedia =>
      entries.expand((e) => e.media).toList(growable: false);

  /// Groups chronological [entries] by `blockId` and orders blocks by [startedAt].
  static List<MomentBlock> groupEntries(List<JournalEntry> entries) {
    if (entries.isEmpty) return const [];

    final byBlock = <String, List<JournalEntry>>{};
    for (final entry in entries) {
      final key = entry.blockId.isNotEmpty ? entry.blockId : entry.id;
      (byBlock[key] ??= []).add(entry);
    }

    final blocks = byBlock.entries.map((pair) {
      final sorted = List<JournalEntry>.from(pair.value)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return MomentBlock(
        blockId: pair.key,
        dayKey: sorted.first.dayKey,
        startedAt: sorted.first.createdAt,
        lastActivityAt: sorted.last.createdAt,
        entries: List<JournalEntry>.unmodifiable(sorted),
      );
    }).toList();

    blocks.sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return blocks;
  }
}

/// Search hit returned by FTS5 query.
@immutable
class EntrySearchHit {
  const EntrySearchHit({
    required this.entry,
    required this.snippet,
  });

  final JournalEntry entry;
  final String snippet;
}
