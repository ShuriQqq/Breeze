import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/stats_models.dart';

/// Interactive weekly/monthly bar chart switching between thoughts & words.
class WritingTrendCard extends StatefulWidget {
  const WritingTrendCard({
    super.key,
    required this.weekly,
    required this.monthly,
  });

  final List<PeriodVolumePoint> weekly;
  final List<PeriodVolumePoint> monthly;

  @override
  State<WritingTrendCard> createState() => _WritingTrendCardState();
}

class _WritingTrendCardState extends State<WritingTrendCard> {
  TrendGranularity _granularity = TrendGranularity.weekly;
  TrendMetric _metric = TrendMetric.entries;
  int? _selectedIndex;

  List<PeriodVolumePoint> get _points =>
      _granularity == TrendGranularity.weekly ? widget.weekly : widget.monthly;

  int _resolvedSelectedIndex(List<PeriodVolumePoint> points) {
    if (points.isEmpty) return 0;
    if (_selectedIndex != null &&
        _selectedIndex! >= 0 &&
        _selectedIndex! < points.length) {
      return _selectedIndex!;
    }
    for (var i = points.length - 1; i >= 0; i--) {
      if (points[i].entryCount > 0 || points[i].wordCount > 0) return i;
    }
    return points.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final reducedMotion = BreezeMotion.shouldReduceMotion(context);
    final points = _points;
    final selectedIdx = _resolvedSelectedIndex(points);
    final selectedPoint = points.isEmpty ? null : points[selectedIdx];

    var maxVal = 1;
    for (final p in points) {
      final v = p.valueFor(_metric);
      if (v > maxVal) maxVal = v;
    }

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'Writing trend',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _SegmentedPill<TrendGranularity>(
                    values: TrendGranularity.values,
                    selected: _granularity,
                    labelOf: (g) => g.label,
                    onChanged: (g) {
                      BreezeHaptics.selection();
                      setState(() {
                        _granularity = g;
                        _selectedIndex = null;
                      });
                    },
                  ),
                  _SegmentedPill<TrendMetric>(
                    values: TrendMetric.values,
                    selected: _metric,
                    labelOf: (m) => m.label,
                    onChanged: (m) {
                      BreezeHaptics.selection();
                      setState(() => _metric = m);
                    },
                  ),
                ],
              ),
            ],
          ),
          if (selectedPoint != null) ...[
            const SizedBox(height: 8),
            Text(
              '${selectedPoint.fullLabel} · ${selectedPoint.entryCount} ${selectedPoint.entryCount == 1 ? 'thought' : 'thoughts'} · ${selectedPoint.wordCount} ${selectedPoint.wordCount == 1 ? 'word' : 'words'}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.inkMuted)
                  .merge(BreezeTheme.tabularStyle),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(points.length, (i) {
                final point = points[i];
                final value = point.valueFor(_metric);
                final isSelected = i == selectedIdx;
                final ratio = value == 0 ? 0.0 : math.max(0.08, value / maxVal);

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      BreezeHaptics.selection();
                      setState(() => _selectedIndex = i);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isSelected && value > 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '$value',
                                maxLines: 1,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontSize: 10,
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedContainer(
                                duration: reducedMotion
                                    ? Duration.zero
                                    : BreezeMotion.expressiveDuration,
                                curve: Curves.easeOutCubic,
                                width: double.infinity,
                                height: value == 0 ? 4 : 92 * ratio,
                                decoration: BoxDecoration(
                                  color: value == 0
                                      ? scheme.surfaceContainerHigh
                                      : (isSelected
                                          ? scheme.primary
                                          : scheme.primary
                                              .withValues(alpha: 0.28)),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(10),
                                    bottom: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 16,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                point.label,
                                maxLines: 1,
                                softWrap: false,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontSize: 10,
                                      color: isSelected
                                          ? colors.inkPrimary
                                          : colors.inkMuted,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedPill<T> extends StatelessWidget {
  const _SegmentedPill({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: values.map((item) {
          final isSelected = item == selected;
          return GestureDetector(
            onTap: () => onChanged(item),
            child: AnimatedContainer(
              duration: BreezeMotion.microDuration,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? colors.bubbleSurface : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                labelOf(item),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isSelected ? colors.inkPrimary : colors.inkMuted,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}
