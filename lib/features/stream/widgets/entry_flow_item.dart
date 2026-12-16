import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/features/stream/widgets/entry_markdown_body.dart';
import 'package:breeze/features/stream/widgets/entry_media_strip.dart';

/// Bubble-free open editorial entry row inside an expanded [MomentDetailScreen].
class EntryFlowItem extends StatelessWidget {
  const EntryFlowItem({
    super.key,
    required this.entry,
    required this.mediaStorage,
    required this.showTimestamp,
    required this.isSelectionMode,
    required this.isSelected,
    required this.isHighlighted,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleCheckbox,
    this.onTagTap,
  });

  final JournalEntry entry;
  final MediaStorageService? mediaStorage;
  final bool showTimestamp;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isHighlighted;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final void Function(int lineIndex) onToggleCheckbox;
  final void Function(String tag)? onTagTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    final Color? washColor;
    if (isSelected) {
      washColor = colors.bubbleSelected;
    } else if (isHighlighted) {
      washColor = colors.bubbleHighlight;
    } else {
      washColor = null;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: BreezeMotion.microDuration,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: washColor,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: scheme.primary, width: 1.4)
              : null,
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isSelectionMode)
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 12),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Icon(
                      isSelected
                          ? Symbols.check_circle
                          : Symbols.radio_button_unchecked,
                      size: 22,
                      color: isSelected ? scheme.primary : colors.inkMuted,
                      fill: isSelected ? 1 : 0,
                    ),
                  ),
                )
              else if (entry.isStarred)
                Container(
                  width: 3,
                  margin: const EdgeInsets.only(right: 10, top: 2, bottom: 2),
                  decoration: BoxDecoration(
                    color: colors.streakAccent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showTimestamp || entry.isStarred)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            if (showTimestamp)
                              Text(
                                DateKeyUtils.formatTimeLabel(entry.createdAt),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: colors.inkMuted),
                              ),
                            if (showTimestamp && entry.isStarred)
                              const SizedBox(width: 6),
                            if (entry.isStarred)
                              Icon(
                                Symbols.star,
                                size: 15,
                                color: colors.streakAccent,
                                fill: 1,
                              ),
                          ],
                        ),
                      ),
                    if (entry.body.trim().isNotEmpty)
                      EntryMarkdownBody(
                        body: entry.body,
                        onToggleCheckbox:
                            isSelectionMode ? null : onToggleCheckbox,
                        onTagTap: isSelectionMode ? null : onTagTap,
                      ),
                    if (entry.media.isNotEmpty) ...[
                      if (entry.body.trim().isNotEmpty)
                        const SizedBox(height: 10),
                      EntryMediaStrip(
                        media: entry.media,
                        mediaStorage: mediaStorage,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Long-press action menu for an individual [JournalEntry].
enum EntryAction { star, edit, copy, selectMultiple, delete }

Future<EntryAction?> showEntryActionsSheet(
  BuildContext context, {
  required JournalEntry entry,
}) {
  final colors = BreezeColors.of(context);
  return showModalBottomSheet<EntryAction>(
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
                leading: Icon(
                  Symbols.star,
                  fill: entry.isStarred ? 1 : 0,
                  color: entry.isStarred ? colors.streakAccent : null,
                ),
                title: Text(entry.isStarred ? 'Unstar moment' : 'Star moment'),
                onTap: () => Navigator.of(context).pop(EntryAction.star),
              ),
              ListTile(
                leading: const Icon(Symbols.edit),
                title: const Text('Edit thought'),
                onTap: () => Navigator.of(context).pop(EntryAction.edit),
              ),
              if (entry.body.trim().isNotEmpty)
                ListTile(
                  leading: const Icon(Symbols.content_copy),
                  title: const Text('Copy text'),
                  onTap: () => Navigator.of(context).pop(EntryAction.copy),
                ),
              ListTile(
                leading: const Icon(Symbols.checklist),
                title: const Text('Select multiple'),
                onTap: () =>
                    Navigator.of(context).pop(EntryAction.selectMultiple),
              ),
              ListTile(
                leading: Icon(
                  Symbols.delete,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(EntryAction.delete),
              ),
            ],
          ),
        ),
      );
    },
  );
}
