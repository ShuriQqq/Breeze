import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/features/stream/widgets/entry_markdown_body.dart';
import 'package:breeze/features/stream/widgets/entry_media_strip.dart';

/// Expandable Material 3 Expressive Moment Card representing one 10-min block.
class MomentCard extends StatelessWidget {
  const MomentCard({
    super.key,
    required this.block,
    required this.mediaStorage,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleCheckbox,
    this.onTagTap,
  });

  final MomentBlock block;
  final MediaStorageService? mediaStorage;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final void Function(JournalEntry entry, int lineIndex) onToggleCheckbox;
  final void Function(String tag)? onTagTap;

  static const int _maxPreviewEntries = 3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final previewEntries = block.entries.take(_maxPreviewEntries).toList();
    final hiddenCount = block.entries.length - previewEntries.length;
    final allMedia = block.allMedia;

    return Material(
      color: colors.bubbleSurface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.42),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      DateKeyUtils.formatTimeLabel(block.startedAt),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  if (block.entryCount > 1) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${block.entryCount} thoughts',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                  const Spacer(),
                  if (block.hasStarred) ...[
                    Icon(
                      Symbols.star,
                      size: 17,
                      color: colors.streakAccent,
                      fill: 1,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    Symbols.open_in_full,
                    size: 15,
                    color: colors.inkMuted.withValues(alpha: 0.75),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < previewEntries.length; i++) ...[
                if (previewEntries[i].body.trim().isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == previewEntries.length - 1 ? 0 : 8,
                    ),
                    child: EntryMarkdownBody(
                      body: previewEntries[i].body,
                      onToggleCheckbox: (lineIndex) =>
                          onToggleCheckbox(previewEntries[i], lineIndex),
                      onTagTap: onTagTap,
                    ),
                  ),
              ],
              if (hiddenCount > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+$hiddenCount more · Tap to open',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.inkMuted,
                        ),
                  ),
                ),
              ],
              if (allMedia.isNotEmpty) ...[
                const SizedBox(height: 10),
                EntryMediaStrip(
                  media: allMedia,
                  mediaStorage: mediaStorage,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Long-press action menu for a [MomentBlock] card.
enum MomentCardAction { open, copyAll, deleteMoment }

Future<MomentCardAction?> showMomentCardActionsSheet(BuildContext context) {
  return showModalBottomSheet<MomentCardAction>(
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
                leading: const Icon(Symbols.open_in_full),
                title: const Text('Open & add to moment'),
                onTap: () => Navigator.of(context).pop(MomentCardAction.open),
              ),
              ListTile(
                leading: const Icon(Symbols.content_copy),
                title: const Text('Copy moment text'),
                onTap: () =>
                    Navigator.of(context).pop(MomentCardAction.copyAll),
              ),
              ListTile(
                leading: Icon(
                  Symbols.delete,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete moment',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () =>
                    Navigator.of(context).pop(MomentCardAction.deleteMoment),
              ),
            ],
          ),
        ),
      );
    },
  );
}
