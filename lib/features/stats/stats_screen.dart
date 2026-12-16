import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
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

/// Full offline Streaks & Stats view powered by SQLite aggregates.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  void _openDay(BuildContext context, DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamScreen(initialDate: date),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(statsSnapshotProvider);
    final snapshot = statsAsync.valueOrNull ?? JournalStatsSnapshot.empty;
    final colors = BreezeColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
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
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
          sliver: SliverList.list(
            children: [
              StatsOverviewCard(snapshot: snapshot),
              if (snapshot.totalActiveDays == 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Your rhythm starts with a single thought',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: colors.inkPrimary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.tonal(
                        onPressed: () => _openDay(context, DateTime.now()),
                        child: const Text('Write today'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ActivityHeatmapCard(
                weeks: snapshot.heatmapWeeks,
                onOpenDay: (date) => _openDay(context, date),
              ),
              const SizedBox(height: 14),
              WritingTrendCard(
                weekly: snapshot.weeklyTrend,
                monthly: snapshot.monthlyTrend,
              ),
              const SizedBox(height: 14),
              TimeOfDayRhythmCard(
                buckets: snapshot.timeOfDayBuckets,
                peak: snapshot.peakTimeBucket,
              ),
              if (snapshot.hasMoodData) ...[
                const SizedBox(height: 14),
                MoodBreakdownCard(items: snapshot.moodBreakdown),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
