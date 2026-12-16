import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/features/calendar/widgets/year_month_jumper_sheet.dart';
import 'package:breeze/features/stream/widgets/mood_picker_sheet.dart';

/// Composable horizontal filter chips for [SearchScreen].
class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.filter,
    required this.allTags,
    required this.activeYears,
    required this.onChanged,
  });

  final SearchFilter filter;
  final List<String> allTags;
  final List<int> activeYears;
  final ValueChanged<SearchFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final showTagChip = allTags.isNotEmpty || (filter.tag?.isNotEmpty ?? false);

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterChip(
            avatar: const Icon(Symbols.image, size: 16),
            label: const Text('Photos'),
            selected: filter.onlyPhotos,
            onSelected: (v) {
              BreezeHaptics.selection();
              onChanged(filter.copyWith(onlyPhotos: v));
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Symbols.star, size: 16),
            label: const Text('Starred'),
            selected: filter.onlyStarred,
            onSelected: (v) {
              BreezeHaptics.selection();
              onChanged(filter.copyWith(onlyStarred: v));
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Symbols.date_range, size: 16),
            label: Text(_timeLabel(filter)),
            selected: filter.timeRange != SearchTimeRange.all,
            onSelected: (_) => _pickTimeRange(context),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(
              filter.mood == null
                  ? 'Mood'
                  : '${filter.mood!.emoji} ${filter.mood!.label}',
            ),
            selected: filter.mood != null,
            onSelected: (_) => _pickMood(context),
          ),
          if (showTagChip) ...[
            const SizedBox(width: 8),
            FilterChip(
              label: Text(
                filter.tag == null ? '#Tags' : '#${filter.tag}',
              ),
              selected: filter.tag != null,
              onSelected: (_) => _pickTag(context),
            ),
          ],
          const SizedBox(width: 8),
          ActionChip(
            avatar: const Icon(Symbols.sort, size: 16),
            label: Text(filter.sortOrder.label),
            onPressed: () => _pickSort(context),
          ),
        ],
      ),
    );
  }

  String _timeLabel(SearchFilter f) {
    if (f.timeRange == SearchTimeRange.customMonth &&
        f.customYear != null &&
        f.customMonth != null) {
      final dt = DateTime(f.customYear!, f.customMonth!, 1);
      return DateFormat('MMM yyyy').format(dt);
    }
    return f.timeRange == SearchTimeRange.all ? 'Time' : f.timeRange.label;
  }

  Future<void> _pickMood(BuildContext context) async {
    final res = await showMoodSelectionSheet(context, currentMood: filter.mood);
    if (res == null) return;
    if (res.mood == null) {
      onChanged(filter.copyWith(clearMood: true));
    } else {
      onChanged(filter.copyWith(mood: res.mood));
    }
  }

  Future<void> _pickTimeRange(BuildContext context) async {
    final chosen = await showModalBottomSheet<SearchTimeRange>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: SearchTimeRange.values.map((range) {
              return ListTile(
                title: Text(range.label),
                trailing: filter.timeRange == range
                    ? const Icon(Symbols.check)
                    : null,
                onTap: () => Navigator.of(context).pop(range),
              );
            }).toList(),
          ),
        );
      },
    );
    if (chosen == null || !context.mounted) return;
    if (chosen == SearchTimeRange.customMonth) {
      final now = DateTime.now();
      final picked = await showYearMonthJumperSheet(
        context,
        initialYear: filter.customYear ?? now.year,
        initialMonth: filter.customMonth ?? now.month,
        activeYears: activeYears,
      );
      if (picked != null) {
        onChanged(
          filter.copyWith(
            timeRange: SearchTimeRange.customMonth,
            customYear: picked.year,
            customMonth: picked.month,
          ),
        );
      }
      return;
    }
    onChanged(filter.copyWith(timeRange: chosen));
  }

  Future<void> _pickTag(BuildContext context) async {
    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Filter by #tag',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    if (filter.tag != null)
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(''),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: allTags.map((tag) {
                    return ChoiceChip(
                      label: Text('#$tag'),
                      selected: filter.tag == tag,
                      onSelected: (_) => Navigator.of(context).pop(tag),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null) return;
    if (picked.isEmpty) {
      onChanged(filter.copyWith(clearTag: true));
    } else {
      onChanged(filter.copyWith(tag: picked));
    }
  }

  Future<void> _pickSort(BuildContext context) async {
    final chosen = await showModalBottomSheet<SearchSortOrder>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: SearchSortOrder.values.map((order) {
              return ListTile(
                title: Text(order.label),
                trailing: filter.sortOrder == order
                    ? const Icon(Symbols.check)
                    : null,
                onTap: () => Navigator.of(context).pop(order),
              );
            }).toList(),
          ),
        );
      },
    );
    if (chosen != null) {
      onChanged(filter.copyWith(sortOrder: chosen));
    }
  }
}
