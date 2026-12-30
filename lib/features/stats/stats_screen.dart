import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/models/stats_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/settings/settings_screen.dart';
import 'package:breeze/features/stats/widgets/activity_heatmap_card.dart';
import 'package:breeze/features/stats/widgets/mood_breakdown_card.dart';
import 'package:breeze/features/stats/widgets/stats_overview_card.dart';
import 'package:breeze/features/stats/widgets/time_of_day_rhythm_card.dart';
import 'package:breeze/features/stats/widgets/writing_trend_card.dart';
import 'package:breeze/features/stream/stream_screen.dart';

/// Full offline adaptive Streaks & Stats view powered by SQLite aggregates.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  JournalStatsSnapshot _lastSnapshot = JournalStatsSnapshot.empty;

  void _openDay(BuildContext context, DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamScreen(initialDate: date),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final JournalStatsSnapshot snapshot;
    if (widget.isActive) {
      final statsAsync = ref.watch(statsSnapshotProvider);
      if (statsAsync.hasValue) {
        _lastSnapshot = statsAsync.value!;
      }
      snapshot = statsAsync.valueOrNull ?? _lastSnapshot;
    } else {
      snapshot = _lastSnapshot;
    }
    final themeSettings = ref.watch(themeSettingsProvider);
    final colors = BreezeColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isCompact = BreezeLayout.isCompact(context);
    final bottomPad = isCompact ? 112.0 : 40.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useBento = constraints.maxWidth >= 820;
        final horizontalPad = constraints.maxWidth >= 600
            ? BreezeSpacing.xl
            : BreezeSpacing.lg;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: BreezeLayout.maxDashboardWidth,
            ),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      BreezeSpacing.md,
                      horizontalPad - 6,
                      BreezeSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Stats',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Search entries',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SearchScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Symbols.search),
                        ),
                        IconButton(
                          tooltip: 'Settings',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Symbols.settings),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    BreezeSpacing.xs,
                    horizontalPad,
                    bottomPad,
                  ),
                  sliver: SliverList.list(
                    children: [
                      StatsOverviewCard(snapshot: snapshot),
                      if (snapshot.totalActiveDays == 0) ...[
                        const SizedBox(height: BreezeSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer
                                .withValues(alpha: 0.52),
                            borderRadius: BreezeRadii.card,
                            border: Border.all(
                              color: scheme.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              PipMascot(
                                size: 36,
                                mood: PipMood.curious,
                                interactive: false,
                                reduceMotion: themeSettings.reduceMotion,
                                decorative: true,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Your rhythm starts with a single thought',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: colors.inkPrimary),
                                ),
                              ),
                              const SizedBox(width: BreezeSpacing.sm),
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () =>
                                    _openDay(context, DateTime.now()),
                                child: const Text('Write today'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: BreezeSpacing.md),
                      ActivityHeatmapCard(
                        weeks: snapshot.heatmapWeeks,
                        onOpenDay: (date) => _openDay(context, date),
                      ),
                      const SizedBox(height: BreezeSpacing.md),
                      if (useBento)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: WritingTrendCard(
                                weekly: snapshot.weeklyTrend,
                                monthly: snapshot.monthlyTrend,
                              ),
                            ),
                            const SizedBox(width: BreezeSpacing.md),
                            Expanded(
                              flex: 5,
                              child: Column(
                                children: [
                                  TimeOfDayRhythmCard(
                                    buckets: snapshot.timeOfDayBuckets,
                                    peak: snapshot.peakTimeBucket,
                                  ),
                                  if (snapshot.hasMoodData) ...[
                                    const SizedBox(height: BreezeSpacing.md),
                                    MoodBreakdownCard(
                                      items: snapshot.moodBreakdown,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        WritingTrendCard(
                          weekly: snapshot.weeklyTrend,
                          monthly: snapshot.monthlyTrend,
                        ),
                        const SizedBox(height: BreezeSpacing.md),
                        TimeOfDayRhythmCard(
                          buckets: snapshot.timeOfDayBuckets,
                          peak: snapshot.peakTimeBucket,
                        ),
                        if (snapshot.hasMoodData) ...[
                          const SizedBox(height: BreezeSpacing.md),
                          MoodBreakdownCard(items: snapshot.moodBreakdown),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
