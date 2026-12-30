import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Expressive Material 3 month calendar grid with logged/completed/mood markers.
class MonthCalendarGrid extends StatelessWidget {
  const MonthCalendarGrid({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.daysByKey,
    required this.onSelectDate,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onHeaderTap,
    required this.onJumpToday,
  });

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final Map<String, JournalDay> daysByKey;
  final void Function(DateTime date) onSelectDate;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onHeaderTap;
  final VoidCallback onJumpToday;

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static final DateFormat _monthYearFmt = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final now = DateTime.now();
    final isCurrentMonth =
        focusedMonth.year == now.year && focusedMonth.month == now.month;

    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Mon=1 -> 0 blanks
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return BreezeSurfaceCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      borderRadius: BreezeRadii.heroCard,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Material(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BreezeRadii.fullPill,
                        child: InkWell(
                          borderRadius: BreezeRadii.fullPill,
                          onTap: onHeaderTap,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      _monthYearFmt.format(firstOfMonth),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Symbols.arrow_drop_down, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!isCurrentMonth) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: onJumpToday,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text('Today'),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Previous month',
                visualDensity: VisualDensity.compact,
                onPressed: onPrevMonth,
                icon: const Icon(Symbols.chevron_left),
              ),
              IconButton(
                tooltip: 'Next month',
                visualDensity: VisualDensity.compact,
                onPressed: onNextMonth,
                icon: const Icon(Symbols.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: BreezeSpacing.sm),
          Row(
            children: _weekdays
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.inkMuted,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: BreezeSpacing.sm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 0.86,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leadingBlanks + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(
                focusedMonth.year,
                focusedMonth.month,
                dayNumber,
              );
              final key = DateKeyUtils.toDayKey(date);
              final dayData = daysByKey[key];
              final isSelected = DateKeyUtils.isSameDay(date, selectedDate);
              final isToday = DateKeyUtils.isSameDay(date, now);
              final hasEntry = (dayData?.entryCount ?? 0) > 0;
              final isCompleted = dayData?.isCompleted ?? false;
              final mood = dayData?.mood;

              final Color bg;
              final Color fg;
              final Border? border;

              if (isSelected) {
                bg = scheme.primary;
                fg = scheme.onPrimary;
                border = null;
              } else if (isCompleted) {
                bg = colors.streakAccent.withValues(alpha: 0.16);
                fg = colors.inkPrimary;
                border = Border.all(
                  color: colors.streakAccent.withValues(alpha: 0.72),
                  width: 1.5,
                );
              } else if (hasEntry) {
                bg = scheme.primaryContainer.withValues(alpha: 0.55);
                fg = scheme.onPrimaryContainer;
                border = isToday
                    ? Border.all(color: scheme.primary, width: 1.6)
                    : null;
              } else {
                bg = Colors.transparent;
                fg = isToday ? scheme.primary : colors.inkPrimary;
                border = isToday
                    ? Border.all(color: scheme.primary, width: 1.6)
                    : null;
              }

              return BreezePressable(
                onTap: () => onSelectDate(date),
                child: AnimatedContainer(
                  duration: BreezeMotion.stateDuration,
                  curve: BreezeMotion.enterCurve,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: isSelected || isCompleted
                        ? BreezeRadii.medium
                        : BreezeRadii.innerTile,
                    border: border,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayNumber.toString(),
                        textScaler: TextScaler.linear(
                          MediaQuery.textScalerOf(context)
                              .scale(1.0)
                              .clamp(1.0, 1.12),
                        ),
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.merge(BreezeTheme.tabularStyle)
                            .copyWith(
                              fontSize: 14,
                              height: 1.08,
                              fontWeight: isSelected || isToday || hasEntry
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: fg,
                            ),
                      ),
                      const SizedBox(height: 2),
                      SizedBox(
                        height: 13,
                        child: Center(
                          child: mood != null
                              ? Text(
                                  mood.emoji,
                                  textScaler: TextScaler.noScaling,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    height: 1.0,
                                  ),
                                )
                              : (hasEntry || isCompleted)
                                  ? Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? scheme.onPrimary
                                            : (isCompleted
                                                ? colors.streakAccent
                                                : scheme.primary),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
