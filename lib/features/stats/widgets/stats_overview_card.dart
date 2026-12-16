import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/data/models/stats_models.dart';

/// Expressive 2x2 streak & completion summary plus volume totals strip.
class StatsOverviewCard extends StatelessWidget {
  const StatsOverviewCard({super.key, required this.snapshot});

  final JournalStatsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final completionPct = (snapshot.completionRate * 100).round();
    final avgWords = snapshot.avgWordsPerActiveDay.round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.bubbleSurface,
        borderRadius: BorderRadius.circular(28),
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
                child: _MetricTile(
                  icon: Symbols.local_fire_department,
                  iconColor: colors.streakAccent,
                  fillIcon: snapshot.currentStreak > 0,
                  tint: colors.streakAccent.withValues(alpha: 0.12),
                  value: snapshot.currentStreak == 1
                      ? '1 day'
                      : '${snapshot.currentStreak} days',
                  label: 'Current streak',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Symbols.emoji_events,
                  iconColor: colors.streakAccent,
                  tint: scheme.surfaceContainerLow,
                  value: snapshot.longestStreak == 1
                      ? '1 day'
                      : '${snapshot.longestStreak} days',
                  label: 'Longest streak',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Symbols.calendar_month,
                  iconColor: scheme.primary,
                  tint: scheme.primary.withValues(alpha: 0.1),
                  value: '${snapshot.totalActiveDays}',
                  label: 'Active days',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Symbols.verified,
                  iconColor: scheme.primary,
                  fillIcon: snapshot.completedDays > 0,
                  tint: scheme.surfaceContainerLow,
                  value: '$completionPct%',
                  label: snapshot.totalActiveDays == 0
                      ? 'Completed'
                      : '${snapshot.completedDays} of ${snapshot.totalActiveDays} done',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _VolumeColumn(
                  value: _formatCount(snapshot.totalEntries),
                  label: 'Thoughts',
                ),
              ),
              Expanded(
                child: _VolumeColumn(
                  value: _formatCount(snapshot.totalWords),
                  label: 'Words',
                ),
              ),
              Expanded(
                child: _VolumeColumn(
                  value: _formatCount(snapshot.totalPhotos),
                  label: 'Photos',
                ),
              ),
            ],
          ),
          if (snapshot.totalActiveDays > 0) ...[
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Avg $avgWords ${avgWords == 1 ? 'word' : 'words'} / active day',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.inkMuted,
                      ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatCount(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.iconColor,
    required this.tint,
    required this.value,
    required this.label,
    this.fillIcon = false,
  });

  final IconData icon;
  final Color iconColor;
  final Color tint;
  final String value;
  final String label;
  final bool fillIcon;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
            fill: fillIcon ? 1 : 0,
            color: iconColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)
                      .merge(BreezeTheme.tabularStyle),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: colors.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VolumeColumn extends StatelessWidget {
  const _VolumeColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700)
              .merge(BreezeTheme.tabularStyle),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: colors.inkMuted),
        ),
      ],
    );
  }
}
