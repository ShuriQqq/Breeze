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
  static final DateFormat _selectedDateFmt = DateFormat('MMM d, yyyy');
  static final DateFormat _monthMarkerFmt = DateFormat('MMM');

  Map<String, HeatmapDayCell> _cellIndex = const {};

  @override
  void initState() {
    super.initState();
    _rebuildIndex();
    _selectedDayKey = _pickDefaultSelectedKey();
    _scheduleScrollToEnd();
  }

  @override
  void didUpdateWidget(covariant ActivityHeatmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.weeks, widget.weeks)) {
      _rebuildIndex();
    }
    if (_selectedDayKey == null || !_cellIndex.containsKey(_selectedDayKey)) {
      _selectedDayKey = _pickDefaultSelectedKey();
    }
    if (oldWidget.weeks.isEmpty && widget.weeks.isNotEmpty) {
      _didInitialScroll = false;
      _scheduleScrollToEnd();
    }
  }

  void _rebuildIndex() {
    final map = <String, HeatmapDayCell>{};
    for (final week in widget.weeks) {
      for (final cell in week) {
        map[cell.dayKey] = cell;
      }
    }
    _cellIndex = map;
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

  void _handleGridTap(Offset localPosition) {
    final w = localPosition.dx ~/ _colWidth;
    final d = localPosition.dy ~/ _colWidth;
    if (w < 0 || w >= widget.weeks.length) return;
    final week = widget.weeks[w];
    if (d < 0 || d >= week.length) return;
    final cell = week[d];
    if (cell.isFuture) return;
    BreezeHaptics.selection();
    setState(() {
      _selectedDayKey = cell.dayKey;
    });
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
        _selectedDayKey == null ? null : _cellIndex[_selectedDayKey];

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
                        GestureDetector(
                          key: const ValueKey('heatmap_grid'),
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (details) =>
                              _handleGridTap(details.localPosition),
                          child: CustomPaint(
                            size: Size(
                              widget.weeks.length * _colWidth - _cellGap,
                              7 * _colWidth - _cellGap,
                            ),
                            painter: _HeatmapGridPainter(
                              weeks: widget.weeks,
                              selectedDayKey: _selectedDayKey,
                              scheme: scheme,
                              selectedBorderColor: colors.streakAccent,
                              cellSize: _cellSize,
                              cellGap: _cellGap,
                              colorForLevel: _colorForLevel,
                            ),
                          ),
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
                                _selectedDateFmt.format(selected.date),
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
    int? lastMonth;
    var lastWeekIndex = -4;

    for (var w = 0; w < weeks.length; w++) {
      final firstCell = weeks[w].first;
      final month = firstCell.date.month;
      if (month != lastMonth) {
        if (w - lastWeekIndex >= 3) {
          markers.add(
            _MonthMarker(weekIndex: w, label: _monthMarkerFmt.format(firstCell.date)),
          );
          lastWeekIndex = w;
        }
        lastMonth = month;
      }
    }
    return markers;
  }
}

class _HeatmapGridPainter extends CustomPainter {
  _HeatmapGridPainter({
    required this.weeks,
    required this.selectedDayKey,
    required this.scheme,
    required this.selectedBorderColor,
    required this.cellSize,
    required this.cellGap,
    required this.colorForLevel,
  });

  final List<List<HeatmapDayCell>> weeks;
  final String? selectedDayKey;
  final ColorScheme scheme;
  final Color selectedBorderColor;
  final double cellSize;
  final double cellGap;
  final Color Function(int level, bool isFuture, ColorScheme scheme)
      colorForLevel;

  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _borderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8;
  static const Radius _cellRadius = Radius.circular(4);

  @override
  void paint(Canvas canvas, Size size) {
    final step = cellSize + cellGap;
    for (var w = 0; w < weeks.length; w++) {
      final week = weeks[w];
      final left = w * step;
      for (var d = 0; d < week.length; d++) {
        final cell = week[d];
        final top = d * step;
        final rect = Rect.fromLTWH(left, top, cellSize, cellSize);
        final rrect = RRect.fromRectAndRadius(rect, _cellRadius);
        _fillPaint.color = colorForLevel(
          cell.intensityLevel,
          cell.isFuture,
          scheme,
        );
        canvas.drawRRect(rrect, _fillPaint);
        if (cell.dayKey == selectedDayKey) {
          _borderPaint.color = selectedBorderColor;
          canvas.drawRRect(rrect.deflate(0.9), _borderPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeatmapGridPainter oldDelegate) {
    return !identical(oldDelegate.weeks, weeks) ||
        oldDelegate.selectedDayKey != selectedDayKey ||
        oldDelegate.scheme != scheme ||
        oldDelegate.selectedBorderColor != selectedBorderColor;
  }
}

class _MonthMarker {
  const _MonthMarker({required this.weekIndex, required this.label});

  final int weekIndex;
  final String label;
}
