import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';

/// Displays "On This Day" (when 1+ year old memories exist) & "Breeze Back".
class MemoryCardsSection extends StatelessWidget {
  const MemoryCardsSection({
    super.key,
    required this.onThisDay,
    required this.hasPastDays,
    required this.onOpenDay,
    required this.onBreezeBackTap,
  });

  final List<DayPreview> onThisDay;
  final bool hasPastDays;
  final void Function(DateTime date) onOpenDay;
  final VoidCallback onBreezeBackTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final nowYear = DateTime.now().year;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final memory in onThisDay) ...[
          _OnThisDayCard(
            memory: memory,
            yearsAgo: nowYear - DateKeyUtils.parseDayKey(memory.day.dayKey).year,
            onTap: () => onOpenDay(
              DateKeyUtils.parseDayKey(memory.day.dayKey),
            ),
          ),
          const SizedBox(height: BreezeSpacing.md),
        ],
        BreezeSurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          borderRadius: BreezeRadii.card,
          onTap: hasPastDays ? onBreezeBackTap : null,
          child: Row(
            children: [
              BreezeMorphBadge(
                startShape: MaterialShapes.circle,
                endShape: MaterialShapes.softBurst,
                morphed: hasPastDays,
                size: 44,
                color: hasPastDays
                    ? colors.streakAccent.withValues(alpha: 0.16)
                    : scheme.surfaceContainerHigh,
                child: Icon(
                  Symbols.casino,
                  color: hasPastDays ? colors.streakAccent : colors.inkMuted,
                  size: 20,
                ),
              ),
              const SizedBox(width: BreezeSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Breeze Back',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      hasPastDays
                          ? 'Drift into a random past day'
                          : 'Past entries will appear here tomorrow',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
              Icon(
                Symbols.arrow_forward_ios,
                size: 16,
                color: hasPastDays
                    ? colors.inkMuted
                    : colors.inkMuted.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OnThisDayCard extends StatelessWidget {
  const _OnThisDayCard({
    required this.memory,
    required this.yearsAgo,
    required this.onTap,
  });

  final DayPreview memory;
  final int yearsAgo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final label =
        yearsAgo == 1 ? '1 year ago today' : '$yearsAgo years ago today';

    return BreezeSurfaceCard(
      padding: const EdgeInsets.all(16),
      borderRadius: BreezeRadii.card,
      color: colors.sunbeam.withValues(alpha: 0.18),
      borderColor: colors.sunbeam.withValues(alpha: 0.5),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: ShapeDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  shape: BreezePolygonBorder(polygon: MaterialShapes.sunny),
                ),
                child: Icon(Symbols.history, size: 15, color: scheme.primary),
              ),
              const SizedBox(width: BreezeSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                ),
              ),
              if (memory.day.mood != null)
                BreezeMoodBadge(mood: memory.day.mood!, size: 28),
            ],
          ),
          if (memory.latestSnippet.isNotEmpty) ...[
            const SizedBox(height: BreezeSpacing.sm),
            Text(
              memory.latestSnippet,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}
