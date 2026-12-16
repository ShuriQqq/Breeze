import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/core/utils/text_utils.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Pill-shaped compose bar with staged photos and a 5-action quick format strip.
class StreamComposeBar extends StatelessWidget {
  const StreamComposeBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.stagedPhotos,
    required this.mediaStorage,
    required this.reduceMotion,
    required this.onSend,
    required this.onPickPhoto,
    required this.onRemovePhoto,
    this.hintText = 'Write a thought…',
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<StagedPhoto> stagedPhotos;
  final MediaStorageService? mediaStorage;
  final bool reduceMotion;
  final VoidCallback onSend;
  final void Function(ImageSource source) onPickPhoto;
  final void Function(int index) onRemovePhoto;
  final String hintText;

  void _openPhotoSheet(BuildContext context) {
    showModalBottomSheet<void>(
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
                  title: const Text('Choose from gallery'),
                  onTap: () {
                    Navigator.of(context).pop();
                    onPickPhoto(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Symbols.photo_camera),
                  title: const Text('Take a photo'),
                  onTap: () {
                    Navigator.of(context).pop();
                    onPickPhoto(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isMobile = Platform.isAndroid || Platform.isIOS;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showFormatStrip = isMobile
        ? (focusNode.hasFocus && keyboardOpen)
        : (focusNode.hasFocus || keyboardOpen);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (stagedPhotos.isNotEmpty) ...[
                _StagedPhotoStrip(
                  photos: stagedPhotos,
                  mediaStorage: mediaStorage,
                  onRemove: onRemovePhoto,
                ),
                const SizedBox(height: 8),
              ],
              AnimatedSize(
                duration: reduceMotion
                    ? Duration.zero
                    : BreezeMotion.microDuration,
                curve: Curves.easeOutCubic,
                child: showFormatStrip
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _QuickFormatStrip(
                          controller: controller,
                          onPhotoTap: () => _openPhotoSheet(context),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Add photo',
                    onPressed: () => _openPhotoSheet(context),
                    icon: Icon(
                      Symbols.add_photo_alternate,
                      color: colors.inkMuted,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.bubbleSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        style: Theme.of(context).textTheme.bodyLarge,
                        decoration: InputDecoration(
                          hintText: hintText,
                          hintStyle: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(color: colors.inkMuted),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      final canSend = value.text.trim().isNotEmpty ||
                          stagedPhotos.isNotEmpty;
                      return BreezePressable(
                        reduceMotion: reduceMotion,
                        onTap: canSend
                            ? () {
                                BreezeHaptics.lightTick();
                                onSend();
                              }
                            : null,
                        child: AnimatedContainer(
                          duration: BreezeMotion.microDuration,
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: canSend
                                ? scheme.primary
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Symbols.arrow_upward,
                            color: canSend
                                ? scheme.onPrimary
                                : colors.inkMuted,
                            weight: 600,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickFormatStrip extends StatelessWidget {
  const _QuickFormatStrip({
    required this.controller,
    required this.onPhotoTap,
  });

  final TextEditingController controller;
  final VoidCallback onPhotoTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FormatChip(
            icon: Symbols.format_bold,
            tooltip: 'Bold',
            onTap: () => TextUtils.wrapSelection(controller, '**', '**'),
          ),
          _FormatChip(
            icon: Symbols.format_italic,
            tooltip: 'Italic',
            onTap: () => TextUtils.wrapSelection(controller, '*', '*'),
          ),
          _FormatChip(
            icon: Symbols.format_list_bulleted,
            tooltip: 'Bullet list',
            onTap: () => TextUtils.toggleLinePrefix(controller, '- '),
          ),
          _FormatChip(
            icon: Symbols.check_box,
            tooltip: 'Checklist',
            onTap: () => TextUtils.toggleLinePrefix(controller, '- [ ] '),
          ),
          _FormatChip(
            icon: Symbols.image,
            tooltip: 'Photo',
            onTap: onPhotoTap,
          ),
        ],
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  const _FormatChip({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            BreezeHaptics.selection();
            onTap();
          },
          child: Tooltip(
            message: tooltip,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Icon(icon, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}

class _StagedPhotoStrip extends StatelessWidget {
  const _StagedPhotoStrip({
    required this.photos,
    required this.mediaStorage,
    required this.onRemove,
  });

  final List<StagedPhoto> photos;
  final MediaStorageService? mediaStorage;
  final void Function(int index) onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final photo = photos[index];
          final file = mediaStorage?.resolveFile(photo.relativePath);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: file != null && file.existsSync()
                      ? Image.file(file, fit: BoxFit.cover)
                      : Container(
                          color: scheme.surfaceContainerHigh,
                          child: const Icon(Symbols.image),
                        ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => onRemove(index),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Symbols.close,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
