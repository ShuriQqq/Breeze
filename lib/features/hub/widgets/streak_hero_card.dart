import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';

/// Expressive streak card with tabular counter and 7-day kinetic rhythm strip.
class StreakHeroCard extends StatelessWidget {
  const StreakHeroCard({
    super.key,
    required this.summary,
    required this.onDayTap,
  });

  final StreakSummary summary;
  final void Function(DateTime date) onDayTap;

  static const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final streak = summary.currentStreak;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bubbleSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.streakAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Symbols.local_fire_department,
                  color: colors.streakAccent,
                  fill: streak > 0 ? 1 : 0,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        streak == 1 ? '1 day streak' : '$streak day streak',
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.merge(BreezeTheme.tabularStyle),
                      ),
                    ),
                    Text(
                      summary.totalActiveDays == 0
                          ? 'Start your rhythm today'
                          : '${summary.totalActiveDays} active ${summary.totalActiveDays == 1 ? 'day' : 'days'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Symbols.emoji_events,
                      size: 14,
                      color: colors.streakAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Best ${summary.longestStreak}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.inkPrimary,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(summary.weekDays.length, (i) {
              final item = summary.weekDays[i];
              final label = _weekdayLabels[i];

              final Color bg;
              final Color fg;
              final Border? border;

              if (item.isCompleted) {
                bg = colors.streakAccent;
                fg = colors.onStreakAccent;
                border = null;
              } else if (item.hasEntries) {
                bg = scheme.primary.withValues(alpha: 0.16);
                fg = scheme.primary;
                border = item.isToday
                    ? Border.all(color: scheme.primary, width: 1.6)
                    : null;
              } else if (item.isToday) {
                bg = scheme.surfaceContainer;
                fg = colors.inkPrimary;
                border = Border.all(color: scheme.primary, width: 1.6);
              } else {
                bg = scheme.surfaceContainerLow;
                fg = colors.inkMuted;
                border = null;
              }

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 6 ? 0 : 6),
                  child: BreezePressable(
                    onTap: () => onDayTap(item.date),
                    child: AnimatedContainer(
                      duration: BreezeMotion.microDuration,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                        border: border,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: fg,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Icon(
                            item.isCompleted
                                ? Symbols.check
                                : (item.hasEntries
                                    ? Symbols.circle
                                    : Symbols.remove),
                            size: item.isCompleted ? 14 : 10,
                            fill: item.hasEntries ? 1 : 0,
                            color: fg,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
