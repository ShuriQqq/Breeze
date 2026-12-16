import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/data/models/stats_models.dart';

/// Weather mood distribution proportions (shown only when moods exist).
class MoodBreakdownCard extends StatelessWidget {
  const MoodBreakdownCard({super.key, required this.items});

  final List<MoodBreakdownItem> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final totalMoodDays = items.fold<int>(0, (sum, item) => sum + item.dayCount);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bubbleSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mood distribution',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '$totalMoodDays ${totalMoodDays == 1 ? 'day' : 'days'}',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: colors.inkMuted)
                    .merge(BreezeTheme.tabularStyle),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < items.length; i++) ...[
            _MoodRow(item: items[i]),
            if (i < items.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _MoodRow extends StatelessWidget {
  const _MoodRow({required this.item});

  final MoodBreakdownItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final pct = (item.share * 100).round();
    final moodColor = item.mood.color(colors);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(item.mood.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.mood.label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Text(
              '${item.dayCount} ${item.dayCount == 1 ? 'day' : 'days'} · $pct%',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: colors.inkMuted)
                  .merge(BreezeTheme.tabularStyle),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 8,
            width: double.infinity,
            color: scheme.surfaceContainerLow,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: item.share.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: moodColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
