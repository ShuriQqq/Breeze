import 'dart:async';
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

/// Time-of-day greeting for the Today Hub header, including special moments
/// like midnight, late night, early morning, and quiet night.
String greetingForTime(DateTime now) {
  final hour = now.hour;
  if (hour == 0) return 'Midnight breeze';
  if (hour < 5) return 'Late night';
  if (hour < 7) return 'Early bird';
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  if (hour < 21) return 'Good evening';
  return 'Quiet night';
}

/// Expressive Today Hub arranged in a Bento grid: tall Today postcard
/// over an equal-height 50/50 row (tall Streak card on left, Breeze Back +
/// Write tiles stacked on right), with recent days below.
class HubScreen extends ConsumerStatefulWidget {
  const HubScreen({
    super.key,
    this.onOpenStats,
    this.onWriteTap,
  });

  /// Optional callback fired when the Streak card is tapped.
  final VoidCallback? onOpenStats;

  /// Optional callback fired when the Bento Write tile is tapped.
  final VoidCallback? onWriteTap;

  @override
  ConsumerState<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends ConsumerState<HubScreen>
    with WidgetsBindingObserver {
  String? _lastRandomDayKey;
  late String _activeDayKey;
  Timer? _midnightTimer;

  static final DateFormat _headerDateFmt = DateFormat('EEE, MMMM d');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeDayKey = DateKeyUtils.toDayKey(DateTime.now());
    _scheduleMidnightRefresh();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDayRollover();
      _scheduleMidnightRefresh();
    }
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      _checkDayRollover();
      _scheduleMidnightRefresh();
    });
  }

  void _checkDayRollover() {
    final latestKey = DateKeyUtils.toDayKey(DateTime.now());
    if (latestKey == _activeDayKey) return;
    setState(() => _activeDayKey = latestKey);
    ref.invalidate(streakSummaryProvider);
    ref.invalidate(onThisDayProvider);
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
    final scheme = Theme.of(context).colorScheme;
    final isCompact = BreezeLayout.isCompact(context);
    final bottomPad = isCompact ? 116.0 : 40.0;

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
        final horizontalPad = constraints.maxWidth >= 600
            ? BreezeSpacing.xl
            : BreezeSpacing.lg;
        final isNarrow = constraints.maxWidth < 360;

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
                      horizontalPad - 3,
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
                                      size: isNarrow ? 36 : 40,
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
                                  greetingForTime(now),
                                  maxLines: 1,
                                  softWrap: false,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _headerDateFmt.format(now),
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
                        const SizedBox(width: BreezeSpacing.md),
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
                      const SizedBox(height: BreezeSpacing.md),
                      IntrinsicHeight(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: isNarrow ? 216 : 232,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: StreakHeroCard(
                                  summary: streak,
                                  reduceMotion: themeSettings.reduceMotion,
                                  onTap: widget.onOpenStats ??
                                      () => _openDay(now),
                                ),
                              ),
                              const SizedBox(width: BreezeSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      flex: 58,
                                      child: BreezeBackGridCell(
                                        hasPastDays: hasPastDays,
                                        reduceMotion:
                                            themeSettings.reduceMotion,
                                        onTap: _breezeBack,
                                      ),
                                    ),
                                    const SizedBox(height: BreezeSpacing.md),
                                    Expanded(
                                      flex: 42,
                                      child: _BentoWriteTile(
                                        reduceMotion:
                                            themeSettings.reduceMotion,
                                        onTap: widget.onWriteTap ??
                                            () => _openDay(now),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      for (final memory in onThisDay) ...[
                        const SizedBox(height: BreezeSpacing.md),
                        OnThisDayGridRow(
                          memory: memory,
                          yearsAgo: now.year -
                              DateKeyUtils.parseDayKey(memory.day.dayKey).year,
                          onTap: () => _openDay(
                            DateKeyUtils.parseDayKey(memory.day.dayKey),
                          ),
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
                                      color: scheme.surfaceContainerHigh,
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
                                    color: scheme.primary,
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

class _BentoWriteTile extends StatefulWidget {
  const _BentoWriteTile({
    required this.onTap,
    this.reduceMotion = false,
  });

  final VoidCallback onTap;
  final bool reduceMotion;

  @override
  State<_BentoWriteTile> createState() => _BentoWriteTileState();
}

class _BentoWriteTileState extends State<_BentoWriteTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = scheme.primary;
    final hoverColor = Color.lerp(
      baseColor,
      scheme.onPrimary,
      isDark ? 0.1 : 0.08,
    )!;

    return MergeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: BreezePressable(
          reduceMotion: widget.reduceMotion,
          isButton: true,
          semanticLabel: 'Write today',
          focusBorderRadius: BreezeRadii.card,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: BreezeMotion.microDuration,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _hovered ? hoverColor : baseColor,
              borderRadius: BreezeRadii.card,
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.24),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Symbols.edit_square,
                      color: scheme.onPrimary,
                      size: 22,
                    ),
                    const SizedBox(width: BreezeSpacing.sm),
                    Text(
                      'Write',
                      maxLines: 1,
                      softWrap: false,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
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

    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDark
                    ? scheme.surfaceContainerLow
                    : colors.bubbleSurface.withValues(alpha: 0.85),
                shape: BoxShape.circle,
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: tooltip,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            onPressed: onTap,
            icon: Icon(icon, color: colors.inkPrimary, size: 20),
          ),
        ],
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
