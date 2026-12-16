import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/backup/backup_models.dart';
import 'package:breeze/features/backup/breeze_zip_exporter.dart';
import 'package:breeze/features/backup/breeze_zip_importer.dart';
import 'package:breeze/features/backup/markdown_exporter.dart';

/// Backup, restore, and Markdown export actions card inside SettingsScreen.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _busy = false;

  Future<void> _exportBreezeBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final theme = ref.read(themeSettingsProvider);
      final appSettings = ref.read(appSettingsProvider);
      final exporter = BreezeZipExporter(
        database: ref.read(breezeDatabaseProvider),
        mediaStorage: ref.read(mediaStorageProvider),
      );
      final result = await exporter.buildBackupArchive(
        preferences: {
          'palette': theme.paletteId.name,
          'themeMode': theme.themeMode.name,
          'reduceMotion': theme.reduceMotion,
          'launchToTodayStream': appSettings.launchToTodayStream,
        },
      );
      await _saveAndOfferShare(
        result: result,
        dialogTitle: 'Save Breeze Backup',
        shareSubject: 'Breeze Journal Backup',
        label:
            'Saved backup (${result.dayCount} days, ${result.entryCount} thoughts)',
      );
    } catch (e) {
      _showMessage('Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportMarkdownArchive() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final exporter = MarkdownExporter(
        database: ref.read(breezeDatabaseProvider),
        mediaStorage: ref.read(mediaStorageProvider),
      );
      final result = await exporter.buildMarkdownArchive();
      await _saveAndOfferShare(
        result: result,
        dialogTitle: 'Export Readable Markdown',
        shareSubject: 'Breeze Markdown Journal Export',
        label:
            'Exported Markdown (${result.dayCount} days, ${result.entryCount} thoughts)',
      );
    } catch (e) {
      _showMessage('Markdown export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAndOfferShare({
    required BackupExportResult result,
    required String dialogTitle,
    required String shareSubject,
    required String label,
  }) async {
    final savedUri = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: result.suggestedFileName,
      bytes: result.bytes,
      mimeType: 'application/zip',
    );
    if (!mounted || savedUri == null) return;

    BreezeHaptics.lightTick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(label),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => _shareArchiveBytes(
              result.suggestedFileName,
              result.bytes,
              shareSubject,
            ),
          ),
        ),
      );
  }

  Future<void> _shareArchiveBytes(
    String fileName,
    Uint8List bytes,
    String subject,
  ) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(p.join(tempDir.path, fileName));
      await tempFile.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path)],
          subject: subject,
        ),
      );
    } catch (_) {
      // Ignore user-cancelled share sheets or desktop fallback errors.
    }
  }

  Future<void> _importBreezeBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Breeze Backup (.breeze.zip)',
        type: FileType.custom,
        allowedExtensions: const ['zip'],
      );
      if (picked == null || !mounted) return;

      final bytes = picked.path != null
          ? await File(picked.path!).readAsBytes()
          : await picked.xFile.readAsBytes();
      if (bytes.isEmpty) {
        _showMessage('Could not read selected backup file.');
        return;
      }

      if (!mounted) return;
      final mode = await _askImportMode(context);
      if (mode == null || !mounted) return;

      final importer = BreezeZipImporter(
        database: ref.read(breezeDatabaseProvider),
        mediaStorage: ref.read(mediaStorageProvider),
      );
      final summary = await importer.importBackupBytes(bytes, mode: mode);
      if (summary.replacedAll && summary.restoredPreferences != null) {
        await _applyRestoredPreferences(summary.restoredPreferences!);
      }

      BreezeHaptics.lightTick();
      final msg = summary.replacedAll
          ? 'Restored ${summary.entriesInserted} thoughts and ${summary.mediaRestored} media files.'
          : 'Merged: ${summary.entriesInserted} added, ${summary.entriesUpdated} updated, ${summary.entriesSkipped} unchanged.';
      _showMessage(msg);
    } on BackupFormatException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Import failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyRestoredPreferences(Map<String, Object?> prefs) async {
    final themeNotifier = ref.read(themeSettingsProvider.notifier);
    final appNotifier = ref.read(appSettingsProvider.notifier);

    final paletteName = prefs['palette'] as String?;
    if (paletteName != null) {
      await themeNotifier.setPalette(BreezePaletteId.fromStorage(paletteName));
    }
    final modeName = prefs['themeMode'] as String?;
    if (modeName != null) {
      final mode = ThemeMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => ThemeMode.system,
      );
      await themeNotifier.setThemeMode(mode);
    }
    final reduce = prefs['reduceMotion'];
    if (reduce is bool) {
      await themeNotifier.setReduceMotion(reduce);
    }
    final launchToToday = prefs['launchToTodayStream'];
    if (launchToToday is bool) {
      await appNotifier.setLaunchToTodayStream(launchToToday);
    }
  }

  Future<BackupImportMode?> _askImportMode(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return showDialog<BackupImportMode>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Import Breeze backup'),
          content: const Text(
            'Merge keeps your current entries and adds missing or newer thoughts.\n\n'
            'Replace All deletes every current entry and photo before restoring this archive.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(ctx).pop(BackupImportMode.replaceAll),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: const Text('Replace All'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(BackupImportMode.merge),
              child: const Text('Merge (Safe)'),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Material(
      color: colors.bubbleSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Backup & Export',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_busy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          ListTile(
            enabled: !_busy,
            leading: Icon(Symbols.archive, color: scheme.primary),
            title: const Text('Export Breeze Backup (.breeze.zip)'),
            subtitle: const Text('Full offline database + photos + covers'),
            onTap: _exportBreezeBackup,
          ),
          Divider(
            height: 1,
            indent: 18,
            endIndent: 18,
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
          ListTile(
            enabled: !_busy,
            leading: Icon(Symbols.unarchive, color: scheme.primary),
            title: const Text('Import Breeze Backup (.breeze.zip)'),
            subtitle: const Text('Merge safely or replace everything'),
            onTap: _importBreezeBackup,
          ),
          Divider(
            height: 1,
            indent: 18,
            endIndent: 18,
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
          ListTile(
            enabled: !_busy,
            leading: Icon(Symbols.markdown, color: colors.inkMuted),
            title: const Text('Export Readable Markdown (.zip)'),
            subtitle: const Text('Clean daily .md files + relative media folder'),
            onTap: _exportMarkdownArchive,
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
