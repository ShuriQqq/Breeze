import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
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
          const SizedBox(height: 12),
        ],
        BreezePressable(
          onTap: hasPastDays ? onBreezeBackTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: colors.bubbleSurface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.42),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Symbols.casino,
                    color: hasPastDays ? scheme.secondary : colors.inkMuted,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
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
                            ? 'Revisit a random past day'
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
                  color: hasPastDays ? colors.inkMuted : colors.inkMuted.withValues(alpha: 0.4),
                ),
              ],
            ),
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

    return BreezePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.sunbeam.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: colors.sunbeam.withValues(alpha: 0.48),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Symbols.history, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                      ),
                ),
                const Spacer(),
                if (memory.day.mood != null) Text(memory.day.mood!.emoji),
              ],
            ),
            if (memory.latestSnippet.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                memory.latestSnippet,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
