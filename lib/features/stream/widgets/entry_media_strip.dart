import 'dart:io';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Displays rounded inline photo attachments for a [JournalEntry].
class EntryMediaStrip extends StatelessWidget {
  const EntryMediaStrip({
    super.key,
    required this.media,
    required this.mediaStorage,
  });

  final List<EntryMedia> media;
  final MediaStorageService? mediaStorage;

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) return const SizedBox.shrink();

    if (media.length == 1) {
      return _PhotoTile(
        item: media.first,
        mediaStorage: mediaStorage,
        isSingle: true,
      );
    }

    return SizedBox(
      height: 148,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          return _PhotoTile(
            item: media[index],
            mediaStorage: mediaStorage,
            isSingle: false,
          );
        },
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.item,
    required this.mediaStorage,
    required this.isSingle,
  });

  final EntryMedia item;
  final MediaStorageService? mediaStorage;
  final bool isSingle;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final file = mediaStorage?.resolveFile(item.relativePath);
    final exists = file != null && file.existsSync();

    if (!exists) {
      return Container(
        height: 96,
        width: isSingle ? 240 : 148,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Symbols.broken_image, color: colors.inkMuted, size: 18),
            const SizedBox(width: 6),
            Text(
              'Photo missing',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.inkMuted),
            ),
          ],
        ),
      );
    }

    final imageChild = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: isSingle
          ? ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 440,
                maxHeight: 300,
              ),
              child: Image.file(
                file,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  width: 240,
                  height: 120,
                  color: scheme.surfaceContainerHigh,
                  alignment: Alignment.center,
                  child: Icon(Symbols.broken_image, color: colors.inkMuted),
                ),
              ),
            )
          : SizedBox(
              height: 148,
              width: 148,
              child: Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: scheme.surfaceContainerHigh,
                  alignment: Alignment.center,
                  child: Icon(Symbols.broken_image, color: colors.inkMuted),
                ),
              ),
            ),
    );

    final tile = GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PhotoLightboxPage(file: file, heroTag: item.id),
          ),
        );
      },
      child: Hero(
        tag: item.id,
        child: imageChild,
      ),
    );

    return isSingle ? Align(alignment: Alignment.centerLeft, child: tile) : tile;
  }
}

/// Full-screen pinch-to-zoom viewer for an inline photo attachment.
class PhotoLightboxPage extends StatelessWidget {
  const PhotoLightboxPage({
    super.key,
    required this.file,
    required this.heroTag,
  });

  final File file;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Hero(
          tag: heroTag,
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: Image.file(file),
          ),
        ),
      ),
    );
  }
}
