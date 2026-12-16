import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/stats_models.dart';

/// Scrollable multi-month activity heatmap with tappable day inspection.
class ActivityHeatmapCard extends StatefulWidget {
  const ActivityHeatmapCard({
    super.key,
    required this.weeks,
    required this.onOpenDay,
  });

  final List<List<HeatmapDayCell>> weeks;
  final void Function(DateTime date) onOpenDay;

  @override
  State<ActivityHeatmapCard> createState() => _ActivityHeatmapCardState();
}

class _ActivityHeatmapCardState extends State<ActivityHeatmapCard> {
  final ScrollController _scrollController = ScrollController();
  String? _selectedDayKey;
  bool _didInitialScroll = false;

  static const double _cellSize = 14.0;
  static const double _cellGap = 3.5;
  static const double _colWidth = _cellSize + _cellGap;
  static const _weekdayLabels = ['M', '', 'W', '', 'F', '', 'S'];

  @override
  void initState() {
    super.initState();
    _selectedDayKey = _pickDefaultSelectedKey();
    _scheduleScrollToEnd();
  }

  @override
  void didUpdateWidget(covariant ActivityHeatmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedDayKey == null || _findCell(_selectedDayKey!) == null) {
      _selectedDayKey = _pickDefaultSelectedKey();
    }
    if (oldWidget.weeks.isEmpty && widget.weeks.isNotEmpty) {
      _didInitialScroll = false;
      _scheduleScrollToEnd();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollToEnd() {
    if (_didInitialScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      _didInitialScroll = true;
    });
  }

  String? _pickDefaultSelectedKey() {
    HeatmapDayCell? latestPast;
    for (final week in widget.weeks.reversed) {
      for (final cell in week.reversed) {
        if (!cell.isFuture) {
          latestPast ??= cell;
          if (cell.entryCount > 0 || cell.isCompleted) {
            return cell.dayKey;
          }
        }
      }
    }
    return latestPast?.dayKey;
  }

  HeatmapDayCell? _findCell(String dayKey) {
    for (final week in widget.weeks) {
      for (final cell in week) {
        if (cell.dayKey == dayKey) return cell;
      }
    }
    return null;
  }

  Color _colorForLevel(int level, bool isFuture, ColorScheme scheme) {
    if (isFuture) {
      return scheme.surfaceContainerLow.withValues(alpha: 0.4);
    }
    return switch (level) {
      0 => scheme.surfaceContainerHigh.withValues(alpha: 0.65),
      1 => scheme.primary.withValues(alpha: 0.24),
      2 => scheme.primary.withValues(alpha: 0.48),
      3 => scheme.primary.withValues(alpha: 0.74),
      _ => scheme.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final selected =
        _selectedDayKey == null ? null : _findCell(_selectedDayKey!);

    final monthLabels = _computeMonthMarkers(widget.weeks);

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity heatmap',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Last ${widget.weeks.length} weeks',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Less',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(fontSize: 10, color: colors.inkMuted),
                  ),
                  const SizedBox(width: 5),
                  for (var lvl = 0; lvl <= 4; lvl++) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _colorForLevel(lvl, false, scheme),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    if (lvl < 4) const SizedBox(width: 3),
                  ],
                  const SizedBox(width: 5),
                  Text(
                    'More',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(fontSize: 10, color: colors.inkMuted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.weeks.isEmpty)
            const SizedBox.shrink()
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 18, right: 6),
                  child: Column(
                    children: List.generate(7, (row) {
                      return Container(
                        height: _cellSize,
                        margin: EdgeInsets.only(bottom: row == 6 ? 0 : _cellGap),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _weekdayLabels[row],
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(fontSize: 10, color: colors.inkMuted),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 18,
                          width: widget.weeks.length * _colWidth,
                          child: Stack(
                            children: [
                              for (final marker in monthLabels)
                                Positioned(
                                  left: marker.weekIndex * _colWidth,
                                  top: 0,
                                  child: Text(
                                    marker.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          fontSize: 10,
                                          color: colors.inkMuted,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var w = 0; w < widget.weeks.length; w++)
                              Padding(
                                padding: EdgeInsets.only(
                                  right: w == widget.weeks.length - 1
                                      ? 0
                                      : _cellGap,
                                ),
                                child: Column(
                                  children: List.generate(
                                    widget.weeks[w].length,
                                    (d) {
                                      final cell = widget.weeks[w][d];
                                      final isSelected =
                                          cell.dayKey == _selectedDayKey;
                                      return Padding(
                                        padding: EdgeInsets.only(
                                          bottom: d == 6 ? 0 : _cellGap,
                                        ),
                                        child: GestureDetector(
                                          onTap: cell.isFuture
                                              ? null
                                              : () {
                                                  BreezeHaptics.selection();
                                                  setState(() {
                                                    _selectedDayKey =
                                                        cell.dayKey;
                                                  });
                                                },
                                          child: Container(
                                            key: ValueKey(
                                              'heatmap_cell_${cell.dayKey}',
                                            ),
                                            width: _cellSize,
                                            height: _cellSize,
                                            decoration: BoxDecoration(
                                              color: _colorForLevel(
                                                cell.intensityLevel,
                                                cell.isFuture,
                                                scheme,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: isSelected
                                                  ? Border.all(
                                                      color:
                                                          colors.streakAccent,
                                                      width: 1.8,
                                                    )
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          if (selected != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                DateFormat('MMM d, yyyy').format(selected.date),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(color: colors.inkPrimary),
                              ),
                            ),
                            if (selected.isCompleted) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Symbols.verified,
                                size: 15,
                                fill: 1,
                                color: colors.streakAccent,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selected.entryCount == 0
                              ? (selected.isCompleted
                                  ? 'Marked done · 0 thoughts'
                                  : 'No thoughts logged')
                              : '${selected.entryCount} ${selected.entryCount == 1 ? 'thought' : 'thoughts'} · ${selected.wordCount} ${selected.wordCount == 1 ? 'word' : 'words'}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colors.inkMuted)
                              .merge(BreezeTheme.tabularStyle),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () => widget.onOpenDay(selected.date),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Open'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<_MonthMarker> _computeMonthMarkers(List<List<HeatmapDayCell>> weeks) {
    final markers = <_MonthMarker>[];
    final fmt = DateFormat('MMM');
    int? lastMonth;
    var lastWeekIndex = -4;

    for (var w = 0; w < weeks.length; w++) {
      final firstCell = weeks[w].first;
      final month = firstCell.date.month;
      if (month != lastMonth) {
        if (w - lastWeekIndex >= 3) {
          markers.add(_MonthMarker(weekIndex: w, label: fmt.format(firstCell.date)));
          lastWeekIndex = w;
        }
        lastMonth = month;
      }
    }
    return markers;
  }
}

class _MonthMarker {
  const _MonthMarker({required this.weekIndex, required this.label});

  final int weekIndex;
  final String label;
}
