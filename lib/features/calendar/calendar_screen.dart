import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/calendar/widgets/month_calendar_grid.dart';
import 'package:breeze/features/calendar/widgets/year_month_jumper_sheet.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/settings/settings_screen.dart';
import 'package:breeze/features/stream/stream_screen.dart';

/// Dedicated adaptive Calendar screen with fast Year/Month jumper & Pip preview.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  String? _lastRandomDayKey;
  Map<String, JournalDay> _lastDaysByKey = const <String, JournalDay>{};
  DayPreview? _lastPreview;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _openDay(DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamScreen(initialDate: date),
      ),
    );
  }

  Future<void> _openJumper() async {
    final years = await ref.read(hubRepositoryProvider).getActiveYears();
    if (!mounted) return;
    final picked = await showYearMonthJumperSheet(
      context,
      initialYear: _focusedMonth.year,
      initialMonth: _focusedMonth.month,
      activeYears: years,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _focusedMonth = DateTime(picked.year, picked.month, 1);
      final maxDay = DateTime(picked.year, picked.month + 1, 0).day;
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        _selectedDate.day.clamp(1, maxDay),
      );
    });
  }

  Future<void> _breezeBack() async {
    final picked = await ref.read(hubRepositoryProvider).pickRandomPastDayKey(
          excludeDayKey: _lastRandomDayKey,
        );
    if (picked == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No past entries to revisit yet')),
        );
      }
      return;
    }
    _lastRandomDayKey = picked;
    final date = DateKeyUtils.parseDayKey(picked);
    if (!mounted) return;
    setState(() {
      _focusedMonth = DateTime(date.year, date.month, 1);
      _selectedDate = date;
    });
    _openDay(date);
  }

  @override
  Widget build(BuildContext context) {
    final selectedKey = DateKeyUtils.toDayKey(_selectedDate);
    final Map<String, JournalDay> daysByKey;
    final DayPreview? preview;
    if (widget.isActive) {
      final monthAsync = ref.watch(
        monthDaysProvider(
          (year: _focusedMonth.year, month: _focusedMonth.month),
        ),
      );
      final previewAsync = ref.watch(dayPreviewProvider(selectedKey));
      daysByKey = monthAsync.valueOrNull ?? _lastDaysByKey;
      preview = previewAsync.valueOrNull ?? _lastPreview;
      if (monthAsync.hasValue) _lastDaysByKey = monthAsync.value!;
      if (previewAsync.hasValue) _lastPreview = previewAsync.value;
    } else {
      daysByKey = _lastDaysByKey;
      preview = _lastPreview;
    }
    final themeSettings = ref.watch(themeSettingsProvider);
    final isCompact = BreezeLayout.isCompact(context);
    final bottomPad = isCompact ? 112.0 : 40.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useSplit = constraints.maxWidth >= 800;
        final horizontalPad = constraints.maxWidth >= 600
            ? BreezeSpacing.xl
            : BreezeSpacing.lg;

        final calendarGrid = MonthCalendarGrid(
          focusedMonth: _focusedMonth,
          selectedDate: _selectedDate,
          daysByKey: daysByKey,
          onSelectDate: (date) => setState(() => _selectedDate = date),
          onPrevMonth: () => setState(() {
            _focusedMonth = DateTime(
              _focusedMonth.year,
              _focusedMonth.month - 1,
              1,
            );
          }),
          onNextMonth: () => setState(() {
            _focusedMonth = DateTime(
              _focusedMonth.year,
              _focusedMonth.month + 1,
              1,
            );
          }),
          onHeaderTap: _openJumper,
          onJumpToday: () {
            final now = DateTime.now();
            setState(() {
              _focusedMonth = DateTime(now.year, now.month, 1);
              _selectedDate = DateTime(now.year, now.month, now.day);
            });
          },
        );

        final previewCard = _SelectedDayPreviewCard(
          date: _selectedDate,
          preview: preview,
          reduceMotion: themeSettings.reduceMotion,
          onOpenDay: () => _openDay(_selectedDate),
        );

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
                            'Calendar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Breeze Back (Random day)',
                          visualDensity: VisualDensity.compact,
                          onPressed: _breezeBack,
                          icon: const Icon(Symbols.casino),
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
                      if (useSplit)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: calendarGrid),
                            const SizedBox(width: BreezeSpacing.lg),
                            Expanded(flex: 4, child: previewCard),
                          ],
                        )
                      else ...[
                        calendarGrid,
                        const SizedBox(height: BreezeSpacing.md),
                        previewCard,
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

class _SelectedDayPreviewCard extends StatelessWidget {
  const _SelectedDayPreviewCard({
    required this.date,
    required this.preview,
    required this.reduceMotion,
    required this.onOpenDay,
  });

  final DateTime date;
  final DayPreview? preview;
  final bool reduceMotion;
  final VoidCallback onOpenDay;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final hasEntries = (preview?.day.entryCount ?? 0) > 0;
    final count = preview?.day.entryCount ?? 0;
    final mood = preview?.day.mood;
    final isCompleted = preview?.day.isCompleted ?? false;
    final pipMood = isCompleted
        ? PipMood.happy
        : (mood != null
            ? PipMood.fromWeatherMood(mood)
            : (hasEntries ? PipMood.breezy : PipMood.calm));

    return BreezeSurfaceCard(
      borderRadius: BreezeRadii.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PipMascot(
                size: 46,
                mood: pipMood,
                interactive: false,
                reduceMotion: reduceMotion,
                decorative: true,
              ),
              const SizedBox(width: BreezeSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        DateKeyUtils.formatHeaderDate(date),
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      hasEntries
                          ? '${DateKeyUtils.formatHeaderSubtitle(date)} · $count ${count == 1 ? 'thought' : 'thoughts'}'
                          : '${DateKeyUtils.formatHeaderSubtitle(date)} · No entry yet',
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
              if (mood != null) ...[
                BreezeMoodBadge(mood: mood, size: 32),
                const SizedBox(width: BreezeSpacing.sm),
              ],
              FilledButton(
                onPressed: onOpenDay,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(hasEntries ? 'Open' : 'Write'),
              ),
            ],
          ),
          if (preview != null && preview!.latestSnippet.isNotEmpty) ...[
            const SizedBox(height: BreezeSpacing.md),
            Text(
              preview!.latestSnippet,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: colors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }
}
