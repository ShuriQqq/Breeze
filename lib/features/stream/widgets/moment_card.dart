import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/features/stream/widgets/entry_markdown_body.dart';
import 'package:breeze/features/stream/widgets/entry_media_strip.dart';

/// Expandable Material 3 Expressive Moment Card representing one 10-min block.
class MomentCard extends StatefulWidget {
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

  @override
  State<MomentCard> createState() => _MomentCardState();
}

class _MomentCardState extends State<MomentCard> {
  static const int _maxPreviewEntries = 3;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final previewEntries =
        widget.block.entries.take(_maxPreviewEntries).toList();
    final hiddenCount = widget.block.entries.length - previewEntries.length;
    final allMedia = widget.block.allMedia;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: _hovered
            ? Color.lerp(
                colors.bubbleSurface,
                scheme.primary,
                isDark ? 0.05 : 0.025,
              )
            : colors.bubbleSurface,
        borderRadius: BreezeRadii.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          borderRadius: BreezeRadii.card,
          child: AnimatedContainer(
            duration: BreezeMotion.microDuration,
            padding: const EdgeInsets.all(BreezeSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: BreezeRadii.card,
              border: Border.all(
                color: _hovered
                    ? scheme.primary.withValues(alpha: 0.4)
                    : scheme.outlineVariant.withValues(
                        alpha: isDark ? 0.5 : 0.62,
                      ),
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
                        color: scheme.primaryContainer.withValues(alpha: 0.72),
                        borderRadius: BreezeRadii.fullPill,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            DateKeyUtils.formatTimeLabel(widget.block.startedAt),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.block.entryCount > 1) ...[
                      const SizedBox(width: BreezeSpacing.sm),
                      Text(
                        '${widget.block.entryCount} thoughts',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: colors.inkMuted),
                      ),
                    ],
                    const Spacer(),
                    if (widget.block.hasStarred) ...[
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
                      color: _hovered
                          ? scheme.primary
                          : colors.inkMuted.withValues(alpha: 0.78),
                    ),
                  ],
                ),
                const SizedBox(height: BreezeSpacing.md),
                for (var i = 0; i < previewEntries.length; i++) ...[
                  if (previewEntries[i].body.trim().isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom:
                            i == previewEntries.length - 1 ? 0 : BreezeSpacing.sm,
                      ),
                      child: EntryMarkdownBody(
                        body: previewEntries[i].body,
                        onToggleCheckbox: (lineIndex) =>
                            widget.onToggleCheckbox(previewEntries[i], lineIndex),
                        onTagTap: widget.onTagTap,
                      ),
                    ),
                ],
                if (hiddenCount > 0) ...[
                  const SizedBox(height: BreezeSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BreezeRadii.fullPill,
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
                  const SizedBox(height: BreezeSpacing.md),
                  EntryMediaStrip(
                    media: allMedia,
                    mediaStorage: widget.mediaStorage,
                  ),
                ],
              ],
            ),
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
