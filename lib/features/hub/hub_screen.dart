import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_logo_mark.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/hub/widgets/memory_cards_section.dart';
import 'package:breeze/features/hub/widgets/streak_hero_card.dart';
import 'package:breeze/features/hub/widgets/today_cta_card.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/settings/settings_screen.dart';
import 'package:breeze/features/stream/stream_screen.dart';

/// Cheerful Today Hub showing streaks, Today's CTA, memories, and recent days.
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

    final streakAsync = ref.watch(streakSummaryProvider);
    final todayDayAsync = ref.watch(dayStreamProvider(todayKey));
    final todayEntriesAsync = ref.watch(dayEntriesStreamProvider(todayKey));
    final onThisDayAsync = ref.watch(onThisDayProvider);
    final recentDaysAsync = ref.watch(recentDaysProvider(todayKey));
    final mediaStorage = ref.watch(mediaStorageProvider);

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
    final hasPastDays =
        recentDays.isNotEmpty || streak.totalActiveDays > (todayEntries.isNotEmpty ? 1 : 0);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
            child: Row(
              children: [
                const BreezeLogoMark(size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greetingFor(now),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        DateFormat('EEEE, MMMM d').format(now),
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: colors.inkMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Search entries',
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
              TodayCtaCard(
                today: now,
                day: todayDay,
                entries: todayEntries,
                mediaStorage: mediaStorage,
                onTap: () => _openDay(now),
              ),
              const SizedBox(height: 14),
              StreakHeroCard(
                summary: streak,
                onDayTap: _openDay,
              ),
              const SizedBox(height: 14),
              MemoryCardsSection(
                onThisDay: onThisDay,
                hasPastDays: hasPastDays,
                onOpenDay: _openDay,
                onBreezeBackTap: _breezeBack,
              ),
              if (recentDays.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Recent days',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                for (final preview in recentDays) ...[
                  _RecentDayCard(
                    preview: preview,
                    onTap: () =>
                        _openDay(DateKeyUtils.parseDayKey(preview.day.dayKey)),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentDayCard extends StatelessWidget {
  const _RecentDayCard({required this.preview, required this.onTap});

  final DayPreview preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final date = DateKeyUtils.parseDayKey(preview.day.dayKey);

    return BreezePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.bubbleSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.42),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        DateKeyUtils.formatHeaderDate(date),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(width: 8),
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
                    const SizedBox(height: 4),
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
            const SizedBox(width: 8),
            if (preview.day.mood != null) ...[
              Text(preview.day.mood!.emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
            ],
            if (preview.day.isCompleted)
              Icon(
                Symbols.verified,
                size: 18,
                fill: 1,
                color: colors.streakAccent,
              ),
          ],
        ),
      ),
    );
  }
}
