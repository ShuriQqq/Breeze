import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';

/// Tall Bento streak card with M3E scalloped flame badge, best-streak pill,
/// bold 46sp rolling numeral, "day streak" label, and active-days count.
class StreakHeroCard extends StatelessWidget {
  const StreakHeroCard({
    super.key,
    required this.summary,
    this.onDayTap,
    this.onTap,
    this.embedded = false,
    this.reduceMotion = false,
  });

  final StreakSummary summary;
  final void Function(DateTime date)? onDayTap;
  final VoidCallback? onTap;
  final bool embedded;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final streak = summary.currentStreak;
    final handleTap =
        onTap ?? (onDayTap != null ? () => onDayTap!(DateTime.now()) : null);
    final isNarrow = MediaQuery.sizeOf(context).width < 360;
    final cellPadding = EdgeInsets.all(isNarrow ? 14 : 18);

    final activeLabel = summary.totalActiveDays == 0
        ? 'Start today'
        : '${summary.totalActiveDays} active ${summary.totalActiveDays == 1 ? 'day' : 'days'}';

    final content = Padding(
      padding: cellPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BreezeMorphBadge(
                startShape: MaterialShapes.circle,
                endShape: MaterialShapes.cookie9Sided,
                morphed: streak > 0,
                size: isNarrow ? 38 : 42,
                reduceMotion: reduceMotion,
                color: colors.streakAccent.withValues(alpha: 0.16),
                borderSide: BorderSide(
                  color: colors.streakAccent.withValues(alpha: 0.4),
                  width: 1.2,
                ),
                child: Icon(
                  Symbols.local_fire_department,
                  color: colors.streakAccent,
                  fill: streak > 0 ? 1 : 0,
                  size: isNarrow ? 19 : 21,
                ),
              ),
              const SizedBox(width: BreezeSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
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
                            size: 13,
                            color: colors.streakAccent,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Best ${summary.longestStreak}',
                            maxLines: 1,
                            softWrap: false,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: colors.inkPrimary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BreezeSpacing.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              BreezeRollingNumber(
                value: streak,
                formatter: (v) => '$v',
                style: Theme.of(context)
                    .textTheme
                    .displayLarge
                    ?.copyWith(
                      fontSize: 48,
                      height: 0.94,
                      letterSpacing: -1.4,
                    )
                    .merge(BreezeTheme.tabularStyle),
              ),
              const SizedBox(height: 2),
              Text(
                'day streak',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.inkPrimary,
                      height: 1.15,
                    ),
              ),
            ],
          ),
          const Spacer(),
          const SizedBox(height: BreezeSpacing.md),
          Text(
            activeLabel,
            maxLines: 2,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: colors.inkMuted),
          ),
        ],
      ),
    );

    if (embedded) {
      return _EmbeddedCellSurface(
        onTap: handleTap,
        reduceMotion: reduceMotion,
        semanticLabel: streak == 1
            ? '1 day streak, $activeLabel. Open stats.'
            : '$streak day streak, $activeLabel. Open stats.',
        child: content,
      );
    }

    return BreezeSurfaceCard(
      padding: EdgeInsets.zero,
      borderRadius: BreezeRadii.card,
      borderColor: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.62),
      onTap: handleTap,
      child: content,
    );
  }
}

class _EmbeddedCellSurface extends StatefulWidget {
  const _EmbeddedCellSurface({
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.reduceMotion = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool reduceMotion;

  @override
  State<_EmbeddedCellSurface> createState() => _EmbeddedCellSurfaceState();
}

class _EmbeddedCellSurfaceState extends State<_EmbeddedCellSurface> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = _hovered
        ? Color.lerp(colors.bubbleSurface, scheme.primary, isDark ? 0.07 : 0.04)!
        : Colors.transparent;

    final body = AnimatedContainer(
      duration: BreezeMotion.microDuration,
      color: bg,
      child: widget.child,
    );

    if (widget.onTap == null) return body;

    return MergeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: BreezePressable(
          isButton: true,
          pressedScale: 0.985,
          reduceMotion: widget.reduceMotion,
          semanticLabel: widget.semanticLabel,
          focusBorderRadius: BorderRadius.zero,
          onTap: widget.onTap,
          child: body,
        ),
      ),
    );
  }
}
