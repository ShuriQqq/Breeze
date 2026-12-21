import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';

/// Displays "Breeze Back" as an equal-weight Swiss Grid cell with top emblem
/// and bottom title/subtitle rhythm matching [StreakHeroCard].
class BreezeBackGridCell extends StatefulWidget {
  const BreezeBackGridCell({
    super.key,
    required this.hasPastDays,
    required this.onTap,
    this.embedded = false,
    this.reduceMotion = false,
  });

  final bool hasPastDays;
  final VoidCallback onTap;
  final bool embedded;
  final bool reduceMotion;

  @override
  State<BreezeBackGridCell> createState() => _BreezeBackGridCellState();
}

class _BreezeBackGridCellState extends State<BreezeBackGridCell> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isNarrow = MediaQuery.sizeOf(context).width < 360;
    final cellPadding = EdgeInsets.all(isNarrow ? 14 : 18);

    final accentColor = widget.hasPastDays ? scheme.primary : colors.inkMuted;
    final subtitle = widget.hasPastDays ? 'Random day' : 'Starts tomorrow';

    final content = Padding(
      padding: cellPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              BreezeMorphBadge(
                startShape: MaterialShapes.circle,
                endShape: MaterialShapes.softBurst,
                morphed: widget.hasPastDays,
                size: isNarrow ? 38 : 42,
                reduceMotion: widget.reduceMotion,
                color: widget.hasPastDays
                    ? accentColor.withValues(alpha: 0.16)
                    : scheme.surfaceContainerHigh,
                borderSide: widget.hasPastDays
                    ? BorderSide(
                        color: accentColor.withValues(alpha: 0.35),
                        width: 1.2,
                      )
                    : BorderSide.none,
                child: Icon(
                  Symbols.casino,
                  color: accentColor,
                  size: isNarrow ? 19 : 21,
                ),
              ),
              const Spacer(),
              Icon(
                Symbols.arrow_outward,
                size: 18,
                color: widget.hasPastDays
                    ? colors.inkMuted
                    : colors.inkMuted.withValues(alpha: 0.35),
              ),
            ],
          ),
          const SizedBox(height: BreezeSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Breeze Back',
                maxLines: 2,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: widget.hasPastDays
                          ? colors.inkPrimary
                          : colors.inkMuted,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: colors.inkMuted),
              ),
            ],
          ),
        ],
      ),
    );

    if (widget.embedded) {
      final bg = _hovered && widget.hasPastDays
          ? Color.lerp(
              colors.bubbleSurface,
              scheme.primary,
              isDark ? 0.07 : 0.04,
            )!
          : Colors.transparent;

      final body = AnimatedContainer(
        duration: BreezeMotion.microDuration,
        color: bg,
        child: content,
      );

      if (!widget.hasPastDays) return body;

      return MergeSemantics(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: BreezePressable(
            isButton: true,
            pressedScale: 0.985,
            reduceMotion: widget.reduceMotion,
            semanticLabel: 'Breeze Back. Open a random past day.',
            focusBorderRadius: BorderRadius.zero,
            onTap: widget.onTap,
            child: body,
          ),
        ),
      );
    }

    return BreezeSurfaceCard(
      padding: EdgeInsets.zero,
      borderRadius: BreezeRadii.card,
      onTap: widget.hasPastDays ? widget.onTap : null,
      child: content,
    );
  }
}

/// Full-width hairline-integrated "On This Day" row inside the Hub Swiss Grid.
class OnThisDayGridRow extends StatelessWidget {
  const OnThisDayGridRow({
    super.key,
    required this.memory,
    required this.yearsAgo,
    required this.onTap,
    this.embedded = false,
  });

  final DayPreview memory;
  final int yearsAgo;
  final VoidCallback onTap;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final label =
        yearsAgo == 1 ? '1 year ago today' : '$yearsAgo years ago today';

    final body = Padding(
      padding: const EdgeInsets.all(16),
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

    if (embedded) {
      return MergeSemantics(
        child: BreezePressable(
          isButton: true,
          pressedScale: 0.99,
          focusBorderRadius: BorderRadius.zero,
          onTap: onTap,
          child: ColoredBox(
            color: colors.sunbeam.withValues(alpha: 0.14),
            child: body,
          ),
        ),
      );
    }

    return BreezeSurfaceCard(
      padding: EdgeInsets.zero,
      borderRadius: BreezeRadii.card,
      color: colors.sunbeam.withValues(alpha: 0.18),
      borderColor: colors.sunbeam.withValues(alpha: 0.5),
      onTap: onTap,
      child: body,
    );
  }
}

/// Legacy stacked wrapper retained for callers that render memories standalone.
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
    final nowYear = DateTime.now().year;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final memory in onThisDay) ...[
          OnThisDayGridRow(
            memory: memory,
            yearsAgo: nowYear - DateKeyUtils.parseDayKey(memory.day.dayKey).year,
            onTap: () => onOpenDay(
              DateKeyUtils.parseDayKey(memory.day.dayKey),
            ),
          ),
          const SizedBox(height: BreezeSpacing.md),
        ],
        BreezeBackGridCell(
          hasPastDays: hasPastDays,
          onTap: onBreezeBackTap,
        ),
      ],
    );
  }
}
