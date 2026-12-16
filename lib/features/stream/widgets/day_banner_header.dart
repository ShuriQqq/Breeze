import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/repositories/journal_repository.dart';
import 'package:breeze/features/stream/widgets/entry_media_strip.dart';

/// Actions available when tapping an existing daily cover banner.
enum BannerAction { view, change, remove }

/// Prompts user to choose Gallery or Camera for a new daily cover banner.
Future<ImageSource?> showBannerSourceSheet(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Symbols.photo_library),
                title: const Text('Choose cover from gallery'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Symbols.photo_camera),
                title: const Text('Take a cover photo'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Shows actions for an existing cover banner (View / Change / Remove).
Future<BannerAction?> showBannerOptionsSheet(BuildContext context) {
  return showModalBottomSheet<BannerAction>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Symbols.fullscreen),
                title: const Text('View full cover'),
                onTap: () => Navigator.of(context).pop(BannerAction.view),
              ),
              ListTile(
                leading: const Icon(Symbols.panorama),
                title: const Text('Change cover'),
                onTap: () => Navigator.of(context).pop(BannerAction.change),
              ),
              ListTile(
                leading: Icon(
                  Symbols.delete,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Remove cover',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(BannerAction.remove),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Opens the cover banner in [PhotoLightboxPage] if the file exists.
void openBannerLightbox(BuildContext context, File file, String heroTag) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PhotoLightboxPage(file: file, heroTag: heroTag),
    ),
  );
}

/// Runs the add/view/change/remove flow for a day's optional cover banner.
Future<void> handleDayBannerTap(
  BuildContext context, {
  required String dayKey,
  required String? currentBannerPath,
  required MediaStorageService? mediaStorage,
  required JournalRepository repository,
}) async {
  Future<void> pickAndSave() async {
    if (mediaStorage == null) return;
    final source = await showBannerSourceSheet(context);
    if (source == null || !context.mounted) return;
    final scheme = Theme.of(context).colorScheme;
    final photo = await mediaStorage.pickAndCropBanner(
      source: source,
      toolbarColor: scheme.primary,
      toolbarWidgetColor: scheme.onPrimary,
    );
    if (photo != null) {
      await repository.setDayBanner(dayKey, photo.relativePath);
    }
  }

  if (currentBannerPath == null) {
    await pickAndSave();
    return;
  }

  final action = await showBannerOptionsSheet(context);
  if (action == null || !context.mounted) return;
  switch (action) {
    case BannerAction.view:
      final file = mediaStorage?.resolveFile(currentBannerPath);
      if (file != null && file.existsSync()) {
        openBannerLightbox(context, file, 'banner_$dayKey');
      }
    case BannerAction.change:
      await pickAndSave();
    case BannerAction.remove:
      await repository.setDayBanner(dayKey, null);
  }
}
