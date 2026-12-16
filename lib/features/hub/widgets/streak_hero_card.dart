import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';

/// Expressive streak card with M3E scalloped cookie badge, rolling tabular
/// counter, and kinetic 7-day rhythm strip.
class StreakHeroCard extends StatelessWidget {
  const StreakHeroCard({
    super.key,
    required this.summary,
    required this.onDayTap,
  });

  final StreakSummary summary;
  final void Function(DateTime date) onDayTap;

  static const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weekdayFullNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final streak = summary.currentStreak;

    return BreezeSurfaceCard(
      borderRadius: BreezeRadii.heroCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BreezeMorphBadge(
                startShape: MaterialShapes.circle,
                endShape: MaterialShapes.cookie9Sided,
                morphed: streak > 0,
                size: 48,
                color: colors.streakAccent.withValues(alpha: 0.16),
                borderSide: BorderSide(
                  color: colors.streakAccent.withValues(alpha: 0.4),
                  width: 1.2,
                ),
                child: Icon(
                  Symbols.local_fire_department,
                  color: colors.streakAccent,
                  fill: streak > 0 ? 1 : 0,
                  size: 24,
                ),
              ),
              const SizedBox(width: BreezeSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: BreezeRollingNumber(
                              value: streak,
                              formatter: (v) =>
                                  v == 1 ? '1 day streak' : '$v day streak',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.merge(BreezeTheme.tabularStyle),
                            ),
                          ),
                        ),
                        const SizedBox(width: BreezeSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BreezeRadii.fullPill,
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
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: colors.inkPrimary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary.totalActiveDays == 0
                          ? 'Start your rhythm today'
                          : '${summary.totalActiveDays} active ${summary.totalActiveDays == 1 ? 'day' : 'days'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: BreezeSpacing.lg),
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
                bg = scheme.primaryContainer;
                fg = scheme.onPrimaryContainer;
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

              final statusLabel = item.isCompleted
                  ? 'completed'
                  : (item.hasEntries
                      ? 'has entries'
                      : (item.isToday ? 'today, not started' : 'no entries'));
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 6 ? 0 : 6),
                  child: BreezePressable(
                    isButton: true,
                    semanticLabel: '${_weekdayFullNames[i]}, $statusLabel',
                    onTap: () => onDayTap(item.date),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: AnimatedContainer(
                        duration: BreezeMotion.stateDuration,
                        curve: BreezeMotion.enterCurve,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: item.isCompleted
                              ? BreezeRadii.fullPill
                              : BreezeRadii.innerTile,
                          border: border,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Text(
                                label,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w700,
                                    ),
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
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
