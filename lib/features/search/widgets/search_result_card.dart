import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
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
    final hasThumb = thumbFile != null && thumbFile.existsSync();

    return BreezePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.bubbleSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.42),
          ),
        ),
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
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${DateKeyUtils.formatHeaderDate(date)} · ${DateKeyUtils.formatHeaderSubtitle(date)}',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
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
                  const SizedBox(height: 8),
                  _HighlightedSnippet(
                    snippet: hit.snippet.trim().isNotEmpty
                        ? hit.snippet
                        : (entry.hasMedia ? 'Photo attachment' : ''),
                  ),
                ],
              ),
            ),
            if (hasThumb) ...[
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: Image.file(thumbFile, fit: BoxFit.cover),
                ),
              ),
            ],
          ],
        ),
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
