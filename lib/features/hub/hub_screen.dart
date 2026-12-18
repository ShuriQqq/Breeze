import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_logo_mark.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/hub/widgets/memory_cards_section.dart';
import 'package:breeze/features/hub/widgets/streak_hero_card.dart';
import 'package:breeze/features/hub/widgets/today_cta_card.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/settings/settings_screen.dart';
import 'package:breeze/features/stream/stream_screen.dart';
import 'package:breeze/features/timeline/timeline_screen.dart';

/// Expressive Today Hub showing Pip's greeting, Today postcard CTA,
/// kinetic streaks, memories, and recent days.
class HubScreen extends ConsumerStatefulWidget {
  const HubScreen({super.key});

  @override
  ConsumerState<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends ConsumerState<HubScreen> {
  String? _lastRandomDayKey;

  String _greetingFor(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _openDay(DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamScreen(initialDate: date),
      ),
    );
  }

  void _openTimeline() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TimelineScreen(),
      ),
    );
  }

  Future<void> _breezeBack() async {
    final picked = await ref.read(hubRepositoryProvider).pickRandomPastDayKey(
          excludeDayKey: _lastRandomDayKey,
        );
    if (picked == null || !mounted) return;
    _lastRandomDayKey = picked;
    _openDay(DateKeyUtils.parseDayKey(picked));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayKey = DateKeyUtils.toDayKey(now);
    final colors = BreezeColors.of(context);
    final isCompact = BreezeLayout.isCompact(context);
    final bottomPad = isCompact ? 112.0 : 40.0;

    final streakAsync = ref.watch(streakSummaryProvider);
    final todayDayAsync = ref.watch(dayStreamProvider(todayKey));
    final todayEntriesAsync = ref.watch(dayEntriesStreamProvider(todayKey));
    final onThisDayAsync = ref.watch(onThisDayProvider);
    final recentDaysAsync = ref.watch(recentDaysProvider(todayKey));
    final mediaStorage = ref.watch(mediaStorageProvider);
    final themeSettings = ref.watch(themeSettingsProvider);

    final streak = streakAsync.valueOrNull ??
        const StreakSummary(
          currentStreak: 0,
          longestStreak: 0,
          totalActiveDays: 0,
          weekDays: [],
        );
    final todayDay = todayDayAsync.valueOrNull;
    final todayEntries = todayEntriesAsync.valueOrNull ?? const <JournalEntry>[];
    final onThisDay = onThisDayAsync.valueOrNull ?? const <DayPreview>[];
    final recentDays = recentDaysAsync.valueOrNull ?? const <DayPreview>[];
    final hasPastDays = recentDays.isNotEmpty ||
        streak.totalActiveDays > (todayEntries.isNotEmpty ? 1 : 0);

    final pipMood = (todayDay?.isCompleted ?? false)
        ? PipMood.happy
        : PipMood.fromWeatherMood(todayDay?.mood);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useBentoRow = constraints.maxWidth >= 780;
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
                        if (isCompact) ...[
                          Tooltip(
                            message: 'Open timeline',
                            excludeFromSemantics: true,
                            child: BreezePressable(
                              reduceMotion: themeSettings.reduceMotion,
                              isButton: true,
                              semanticLabel: 'Open timeline',
                              focusBorderRadius: BreezeRadii.medium,
                              onTap: _openTimeline,
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: ExcludeSemantics(
                                    child: BreezeLogoMark(
                                      size: 40,
                                      mood: pipMood,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: BreezeSpacing.sm),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _greetingFor(now),
                                  maxLines: 1,
                                  softWrap: false,
                                  style:
                                      Theme.of(context).textTheme.headlineSmall,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('EEE, MMMM d').format(now),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(color: colors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                        _HeaderUtilityButton(
                          tooltip: 'Search entries',
                          icon: Symbols.search,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SearchScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: BreezeSpacing.xs),
                        _HeaderUtilityButton(
                          tooltip: 'Settings',
                          icon: Symbols.settings,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    BreezeSpacing.sm,
                    horizontalPad,
                    bottomPad,
                  ),
                  sliver: SliverList.list(
                    children: [
                      TodayCtaCard(
                        today: now,
                        day: todayDay,
                        entries: todayEntries,
                        mediaStorage: mediaStorage,
                        reduceMotion: themeSettings.reduceMotion,
                        onTap: () => _openDay(now),
                      ),
                      const SizedBox(height: BreezeSpacing.lg),
                      if (useBentoRow)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: StreakHeroCard(
                                summary: streak,
                                onDayTap: _openDay,
                              ),
                            ),
                            const SizedBox(width: BreezeSpacing.lg),
                            Expanded(
                              flex: 5,
                              child: MemoryCardsSection(
                                onThisDay: onThisDay,
                                hasPastDays: hasPastDays,
                                onOpenDay: _openDay,
                                onBreezeBackTap: _breezeBack,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        StreakHeroCard(
                          summary: streak,
                          onDayTap: _openDay,
                        ),
                        const SizedBox(height: BreezeSpacing.md),
                        MemoryCardsSection(
                          onThisDay: onThisDay,
                          hasPastDays: hasPastDays,
                          onOpenDay: _openDay,
                          onBreezeBackTap: _breezeBack,
                        ),
                      ],
                      if (recentDays.isNotEmpty) ...[
                        const SizedBox(height: BreezeSpacing.xl),
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Recent days',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  const SizedBox(width: BreezeSpacing.sm),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: BreezeSpacing.sm,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHigh,
                                      borderRadius: BreezeRadii.fullPill,
                                    ),
                                    child: Text(
                                      '${recentDays.length}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _openTimeline,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BreezeSpacing.sm,
                                  vertical: BreezeSpacing.xs,
                                ),
                                minimumSize: const Size(48, 36),
                                tapTargetSize: MaterialTapTargetSize.padded,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Timeline'),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Symbols.chevron_right,
                                    size: 16,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: BreezeSpacing.md),
                        for (final preview in recentDays) ...[
                          _RecentDayCard(
                            preview: preview,
                            onTap: () => _openDay(
                              DateKeyUtils.parseDayKey(preview.day.dayKey),
                            ),
                          ),
                          const SizedBox(height: BreezeSpacing.sm),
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

class _HeaderUtilityButton extends StatelessWidget {
  const _HeaderUtilityButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerLow
            : colors.bubbleSurface.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: colors.inkPrimary, size: 21),
      ),
    );
  }
}

class _RecentDayCard extends StatelessWidget {
  const _RecentDayCard({required this.preview, required this.onTap});

  final DayPreview preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final date = DateKeyUtils.parseDayKey(preview.day.dayKey);

    return BreezeSurfaceCard(
      padding: BreezeSpacing.compactCardPadding,
      borderRadius: BreezeRadii.medium,
      onTap: onTap,
      child: Row(
        children: [
          if (preview.day.mood != null) ...[
            BreezeMoodBadge(mood: preview.day.mood!, size: 36),
            const SizedBox(width: BreezeSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      DateKeyUtils.formatHeaderDate(date),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(width: BreezeSpacing.sm),
                    Flexible(
                      child: Text(
                        '${DateKeyUtils.formatHeaderSubtitle(date)} · ${preview.day.entryCount} ${preview.day.entryCount == 1 ? 'thought' : 'thoughts'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ],
                ),
                if (preview.latestSnippet.isNotEmpty) ...[
                  const SizedBox(height: BreezeSpacing.xs),
                  Text(
                    preview.latestSnippet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: colors.inkMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: BreezeSpacing.sm),
          if (preview.day.isCompleted)
            Icon(
              Symbols.verified,
              size: 18,
              fill: 1,
              color: colors.streakAccent,
            )
          else
            Icon(
              Symbols.chevron_right,
              size: 18,
              color: colors.inkMuted,
            ),
        ],
      ),
    );
  }
}
