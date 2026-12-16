import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/stats_models.dart';

/// Four-bucket local time-of-day writing rhythm distribution card.
class TimeOfDayRhythmCard extends StatelessWidget {
  const TimeOfDayRhythmCard({
    super.key,
    required this.buckets,
    required this.peak,
  });

  final List<TimeOfDayBucket> buckets;
  final TimeOfDayBucket? peak;

  IconData _iconFor(TimeOfDaySlot slot) {
    return switch (slot) {
      TimeOfDaySlot.morning => Symbols.wb_twilight,
      TimeOfDaySlot.afternoon => Symbols.wb_sunny,
      TimeOfDaySlot.evening => Symbols.brightness_4,
      TimeOfDaySlot.night => Symbols.nights_stay,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);

    return BreezeSurfaceCard(
      borderRadius: BreezeRadii.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'When you write',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (peak != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.streakAccent.withValues(alpha: 0.14),
                    borderRadius: BreezeRadii.fullPill,
                  ),
                  child: Text(
                    'Peak · ${peak!.slot.label}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.streakAccent,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < buckets.length; i++) ...[
            _BucketRow(
              icon: _iconFor(buckets[i].slot),
              bucket: buckets[i],
              isPeak: peak?.slot == buckets[i].slot,
            ),
            if (i < buckets.length - 1) const SizedBox(height: BreezeSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _BucketRow extends StatelessWidget {
  const _BucketRow({
    required this.icon,
    required this.bucket,
    required this.isPeak,
  });

  final IconData icon;
  final TimeOfDayBucket bucket;
  final bool isPeak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final pct = (bucket.share * 100).round();
    final barColor = isPeak ? colors.streakAccent : scheme.primary;
    final reduce = BreezeMotion.shouldReduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isPeak ? colors.streakAccent : colors.inkMuted,
            ),
            const SizedBox(width: BreezeSpacing.sm),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: bucket.slot.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight:
                                isPeak ? FontWeight.w700 : FontWeight.w500,
                          ),
                    ),
                    TextSpan(
                      text: ' · ${bucket.slot.hoursLabel}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: BreezeSpacing.sm),
            Text(
              '${bucket.entryCount} ($pct%)',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(
                    color: isPeak ? colors.inkPrimary : colors.inkMuted,
                    fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                  )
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
              tween: Tween<double>(end: bucket.share.clamp(0.0, 1.0)),
              duration: reduce ? Duration.zero : BreezeMotion.expressiveDuration,
              curve: BreezeMotion.enterCurve,
              builder: (context, widthFactor, _) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: widthFactor,
                  child: Container(
                    decoration: BoxDecoration(
                      color: barColor,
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
