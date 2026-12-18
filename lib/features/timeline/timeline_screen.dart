import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_sky_backdrop.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/calendar/widgets/year_month_jumper_sheet.dart';
import 'package:breeze/features/stream/stream_screen.dart';
import 'package:breeze/features/timeline/widgets/timeline_day_card.dart';
import 'package:breeze/features/timeline/widgets/timeline_filter_bar.dart';

/// Vertical postcard timeline of logged days with lazy 30-day pagination,
/// month dividers, filter pills, and quick month jumping.
class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key, this.pageSize = 30});

  final int pageSize;

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  final ScrollController _scrollController = ScrollController();

  TimelineFilter _filter = const TimelineFilter();
  List<DayPreview> _items = const [];
  List<int> _activeYears = const [];
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _totalMatchingDays = 0;
  String? _earliestDayKey;
  int _loadGeneration = 0;
  StreamSubscription<void>? _dbSub;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _dbSub = ref.read(breezeDatabaseProvider).changes.listen((_) {
      _refreshLoadedRange();
    });
    _loadFirstPage();
  }

  @override
  void dispose() {
    _dbSub?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoadingMore || !_hasMore) return;
    if (_scrollController.position.extentAfter < 320) {
      _loadNextPage();
    }
  }

  Future<void> _loadFirstPage() async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoadingInitial = true;
      _isLoadingMore = false;
    });

    final repo = ref.read(hubRepositoryProvider);
    final result = await repo.getTimelinePage(
      limit: widget.pageSize,
      offset: 0,
      filter: _filter,
    );
    final years = await repo.getActiveYears();
    if (!mounted || generation != _loadGeneration) return;

    setState(() {
      _items = result.items;
      _hasMore = result.hasMore;
      _totalMatchingDays = result.totalMatchingDays;
      _earliestDayKey = result.earliestDayKey;
      _activeYears = years;
      _isLoadingInitial = false;
    });
  }

  Future<void> _refreshLoadedRange() async {
    final generation = ++_loadGeneration;
    final targetCount =
        _items.length > widget.pageSize ? _items.length : widget.pageSize;
    final repo = ref.read(hubRepositoryProvider);
    final result = await repo.getTimelinePage(
      limit: targetCount,
      offset: 0,
      filter: _filter,
    );
    final years = await repo.getActiveYears();
    if (!mounted || generation != _loadGeneration) return;

    setState(() {
      _items = result.items;
      _hasMore = result.hasMore;
      _totalMatchingDays = result.totalMatchingDays;
      _earliestDayKey = result.earliestDayKey;
      _activeYears = years;
      _isLoadingInitial = false;
      _isLoadingMore = false;
    });
  }

  Future<void> _loadNextPage() async {
    if (_isLoadingMore || !_hasMore) return;
    final generation = _loadGeneration;
    setState(() => _isLoadingMore = true);

    final result = await ref.read(hubRepositoryProvider).getTimelinePage(
          limit: widget.pageSize,
          offset: _items.length,
          filter: _filter,
        );
    if (!mounted || generation != _loadGeneration) return;

    setState(() {
      _items = [..._items, ...result.items];
      _hasMore = result.hasMore;
      _totalMatchingDays = result.totalMatchingDays;
      _earliestDayKey = result.earliestDayKey;
      _isLoadingMore = false;
    });
  }

  void _updateFilter(TimelineFilter next) {
    if (next == _filter) return;
    setState(() => _filter = next);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _loadFirstPage();
  }

  Future<void> _openMonthJumper() async {
    final now = DateTime.now();
    final picked = await showYearMonthJumperSheet(
      context,
      initialYear: _filter.jumpYear ?? now.year,
      initialMonth: _filter.jumpMonth ?? now.month,
      activeYears: _activeYears,
    );
    if (picked == null || !mounted) return;
    _updateFilter(
      _filter.copyWith(jumpYear: picked.year, jumpMonth: picked.month),
    );
  }

  void _openDay(DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamScreen(initialDate: date),
      ),
    );
  }

  bool _startsNewMonth(int index) {
    if (index == 0) return true;
    final curr = DateKeyUtils.parseDayKey(_items[index].day.dayKey);
    final prev = DateKeyUtils.parseDayKey(_items[index - 1].day.dayKey);
    return curr.year != prev.year || curr.month != prev.month;
  }

  @override
  Widget build(BuildContext context) {
    final themeSettings = ref.watch(themeSettingsProvider);
    final mediaStorage = ref.watch(mediaStorageProvider);
    final colors = BreezeColors.of(context);
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: BreezeSkyBackdrop(
        reduceMotion: themeSettings.reduceMotion,
        intensity: 0.45,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: BreezeLayout.maxReadingWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TimelineTopBar(
                    totalMatchingDays: _totalMatchingDays,
                    isLoading: _isLoadingInitial,
                    onBack: () => Navigator.of(context).pop(),
                    onJumpMonth: _openMonthJumper,
                  ),
                  TimelineFilterBar(
                    filter: _filter,
                    onChanged: _updateFilter,
                  ),
                  Expanded(
                    child: _isLoadingInitial
                        ? const Center(child: CircularProgressIndicator())
                        : _items.isEmpty
                            ? _TimelineEmptyState(
                                hasActiveFilters: _filter.hasActiveFilters,
                                reduceMotion: themeSettings.reduceMotion,
                                onClearFilters: () =>
                                    _updateFilter(const TimelineFilter()),
                                onStartToday: () => _openDay(now),
                              )
                            : CustomScrollView(
                                controller: _scrollController,
                                slivers: [
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                      BreezeSpacing.lg,
                                      BreezeSpacing.sm,
                                      BreezeSpacing.lg,
                                      BreezeSpacing.sm,
                                    ),
                                    sliver: SliverList.builder(
                                      itemCount: _items.length,
                                      itemBuilder: (context, index) {
                                        final preview = _items[index];
                                        final date = DateKeyUtils.parseDayKey(
                                          preview.day.dayKey,
                                        );
                                        final showMonth = _startsNewMonth(index);

                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (showMonth)
                                              TimelineMonthDivider(
                                                date: date,
                                                isFirst: index == 0,
                                              ),
                                            TimelineDayEntry(
                                              preview: preview,
                                              mediaStorage: mediaStorage,
                                              reduceMotion:
                                                  themeSettings.reduceMotion,
                                              referenceNow: now,
                                              onTap: () => _openDay(date),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                  SliverToBoxAdapter(
                                    child: SafeArea(
                                      top: false,
                                      child: _hasMore
                                          ? Padding(
                                              padding: const EdgeInsets.fromLTRB(
                                                BreezeSpacing.lg,
                                                BreezeSpacing.sm,
                                                BreezeSpacing.lg,
                                                BreezeSpacing.xxl,
                                              ),
                                              child: Center(
                                                child: _isLoadingMore
                                                    ? const CircularProgressIndicator()
                                                    : OutlinedButton(
                                                        onPressed: _loadNextPage,
                                                        child: const Text(
                                                          'Load older days',
                                                        ),
                                                      ),
                                              ),
                                            )
                                          : _TimelineOriginFooter(
                                              totalDays: _totalMatchingDays,
                                              earliestDayKey: _earliestDayKey,
                                              hasActiveFilters:
                                                  _filter.hasActiveFilters,
                                              reduceMotion:
                                                  themeSettings.reduceMotion,
                                              colors: colors,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineTopBar extends StatelessWidget {
  const _TimelineTopBar({
    required this.totalMatchingDays,
    required this.isLoading,
    required this.onBack,
    required this.onJumpMonth,
  });

  final int totalMatchingDays;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onJumpMonth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BreezeSpacing.sm,
        BreezeSpacing.sm,
        BreezeSpacing.md,
        BreezeSpacing.xs,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: Icon(Symbols.arrow_back, color: colors.inkPrimary),
          ),
          const SizedBox(width: BreezeSpacing.xs),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    'Timeline',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (!isLoading && totalMatchingDays > 0) ...[
                  const SizedBox(width: BreezeSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BreezeSpacing.sm,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BreezeRadii.fullPill,
                    ),
                    child: Text(
                      '$totalMatchingDays',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.inkMuted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Jump to month',
            onPressed: onJumpMonth,
            icon: Icon(Symbols.calendar_month, color: colors.inkPrimary),
          ),
        ],
      ),
    );
  }
}

class _TimelineEmptyState extends StatelessWidget {
  const _TimelineEmptyState({
    required this.hasActiveFilters,
    required this.reduceMotion,
    required this.onClearFilters,
    required this.onStartToday,
  });

  final bool hasActiveFilters;
  final bool reduceMotion;
  final VoidCallback onClearFilters;
  final VoidCallback onStartToday;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BreezeSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PipMascot(
              size: 76,
              mood: PipMood.curious,
              reduceMotion: reduceMotion,
              decorative: true,
            ),
            const SizedBox(height: BreezeSpacing.md),
            Text(
              hasActiveFilters
                  ? 'No days match these filters'
                  : 'Your timeline starts today',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: BreezeSpacing.sm),
            Text(
              hasActiveFilters
                  ? 'Try clearing a filter to see the rest of your logged days.'
                  : 'Each day you write becomes a postcard you can scroll back through.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.inkMuted,
                  ),
            ),
            const SizedBox(height: BreezeSpacing.xl),
            if (hasActiveFilters)
              FilledButton.tonal(
                onPressed: onClearFilters,
                child: const Text('Clear filters'),
              )
            else
              FilledButton.icon(
                onPressed: onStartToday,
                icon: const Icon(Symbols.edit_square, size: 18),
                label: const Text('Write today'),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimelineOriginFooter extends StatelessWidget {
  const _TimelineOriginFooter({
    required this.totalDays,
    required this.earliestDayKey,
    required this.hasActiveFilters,
    required this.reduceMotion,
    required this.colors,
  });

  final int totalDays;
  final String? earliestDayKey;
  final bool hasActiveFilters;
  final bool reduceMotion;
  final BreezeColors colors;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    String? earliestFormatted;
    if (earliestDayKey != null) {
      try {
        final d = DateKeyUtils.parseDayKey(earliestDayKey!);
        earliestFormatted = DateFormat('MMMM d, yyyy').format(d);
      } on FormatException {
        earliestFormatted = null;
      }
    }

    final dayWord = totalDays == 1 ? 'day' : 'days';
    final subtitle = earliestFormatted == null
        ? '$totalDays $dayWord logged'
        : (hasActiveFilters
            ? '$totalDays matching $dayWord · earliest $earliestFormatted'
            : 'First entry on $earliestFormatted · $totalDays $dayWord logged');

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BreezeSpacing.xl,
        BreezeSpacing.md,
        BreezeSpacing.xl,
        BreezeSpacing.xxxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
            indent: 40,
            endIndent: 40,
          ),
          const SizedBox(height: BreezeSpacing.lg),
          PipMascot(
            size: 56,
            mood: PipMood.calm,
            reduceMotion: reduceMotion,
            decorative: true,
          ),
          const SizedBox(height: BreezeSpacing.sm),
          Text(
            hasActiveFilters
                ? 'End of filtered timeline'
                : 'Where your breeze began',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.inkPrimary,
                ),
          ),
          const SizedBox(height: BreezeSpacing.xs),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.inkMuted,
                ),
          ),
        ],
      ),
    );
  }
}
