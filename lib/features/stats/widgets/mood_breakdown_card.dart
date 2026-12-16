import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/stats_models.dart';

/// Weather mood distribution proportions with M3E mood badges & animated bars.
class MoodBreakdownCard extends StatelessWidget {
  const MoodBreakdownCard({super.key, required this.items});

  final List<MoodBreakdownItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final totalMoodDays = items.fold<int>(0, (sum, item) => sum + item.dayCount);

    return BreezeSurfaceCard(
      borderRadius: BreezeRadii.card,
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
            if (i < items.length - 1) const SizedBox(height: BreezeSpacing.md),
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
    final reduce = BreezeMotion.shouldReduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            BreezeMoodBadge(mood: item.mood, size: 28),
            const SizedBox(width: BreezeSpacing.sm),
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
          borderRadius: BreezeRadii.fullPill,
          child: Container(
            height: 8,
            width: double.infinity,
            color: scheme.surfaceContainerLow,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: item.share.clamp(0.0, 1.0)),
              duration: reduce ? Duration.zero : BreezeMotion.expressiveDuration,
              curve: BreezeMotion.enterCurve,
              builder: (context, widthFactor, _) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: widthFactor,
                  child: Container(
                    decoration: BoxDecoration(
                      color: moodColor,
                      borderRadius: BreezeRadii.fullPill,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
