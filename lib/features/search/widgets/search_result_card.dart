import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Displays one FTS5 / filtered search match with highlighted snippet.
class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    super.key,
    required this.hit,
    required this.mediaStorage,
    required this.onTap,
  });

  final EntrySearchHit hit;
  final MediaStorageService? mediaStorage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final entry = hit.entry;
    final date = DateKeyUtils.parseDayKey(entry.dayKey);
    final firstMedia = entry.media.firstOrNull;
    final thumbFile = firstMedia == null
        ? null
        : mediaStorage?.resolveFile(firstMedia.relativePath);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final thumbCachePx = (60 * dpr).round();

    return BreezeSurfaceCard(
      padding: BreezeSpacing.compactCardPadding,
      borderRadius: BreezeRadii.medium,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.72),
                        borderRadius: BreezeRadii.fullPill,
                      ),
                      child: Text(
                        '${DateKeyUtils.formatHeaderDate(date)} · ${DateKeyUtils.formatHeaderSubtitle(date)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(width: BreezeSpacing.sm),
                    Text(
                      DateKeyUtils.formatTimeLabel(entry.createdAt),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const Spacer(),
                    if (entry.isStarred)
                      Icon(
                        Symbols.star,
                        size: 16,
                        fill: 1,
                        color: colors.streakAccent,
                      ),
                  ],
                ),
                const SizedBox(height: BreezeSpacing.sm),
                _HighlightedSnippet(
                  snippet: hit.snippet.trim().isNotEmpty
                      ? hit.snippet
                      : (entry.hasMedia ? 'Photo attachment' : ''),
                ),
              ],
            ),
          ),
          if (thumbFile != null) ...[
            const SizedBox(width: BreezeSpacing.md),
            ClipRRect(
              borderRadius: BreezeRadii.innerTile,
              child: SizedBox(
                width: 60,
                height: 60,
                child: Image.file(
                  thumbFile,
                  fit: BoxFit.cover,
                  cacheWidth: thumbCachePx,
                  errorBuilder: (_, _, _) => Container(
                    color: scheme.surfaceContainerHigh,
                    alignment: Alignment.center,
                    child: Icon(
                      Symbols.broken_image,
                      size: 18,
                      color: colors.inkMuted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightedSnippet extends StatelessWidget {
  const _HighlightedSnippet({required this.snippet});

  final String snippet;

  static final RegExp _matchSpan = RegExp(r'\[([^\]]+)\]');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseStyle = Theme.of(context).textTheme.bodyMedium!;
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final m in _matchSpan.allMatches(snippet)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: snippet.substring(cursor, m.start)));
      }
      spans.add(
        TextSpan(
          text: m.group(1),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.primary,
            backgroundColor: scheme.primary.withValues(alpha: 0.14),
          ),
        ),
      );
      cursor = m.end;
    }

    if (cursor < snippet.length) {
      spans.add(TextSpan(text: snippet.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }
}
