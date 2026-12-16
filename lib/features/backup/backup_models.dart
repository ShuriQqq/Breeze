import 'dart:typed_data';

/// Strategy used when restoring a `.breeze.zip` archive.
enum BackupImportMode {
  merge,
  replaceAll,
}

/// Thrown when an archive is corrupt, incomplete, or unsupported.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Binary zip payload produced by `.breeze.zip` or Markdown exporters.
class BackupExportResult {
  const BackupExportResult({
    required this.bytes,
    required this.suggestedFileName,
    required this.dayCount,
    required this.entryCount,
    required this.mediaCount,
  });

  final Uint8List bytes;
  final String suggestedFileName;
  final int dayCount;
  final int entryCount;
  final int mediaCount;
}

/// Outcome metrics returned after importing a `.breeze.zip` archive.
class BackupImportSummary {
  const BackupImportSummary({
    required this.daysImported,
    required this.entriesInserted,
    required this.entriesUpdated,
    required this.entriesSkipped,
    required this.mediaRestored,
    required this.replacedAll,
    this.restoredPreferences,
  });

  final int daysImported;
  final int entriesInserted;
  final int entriesUpdated;
  final int entriesSkipped;
  final int mediaRestored;
  final bool replacedAll;
  final Map<String, Object?>? restoredPreferences;
}
