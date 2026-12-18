import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/features/stream/widgets/mood_picker_sheet.dart';

/// Horizontal Material 3 Expressive filter pill strip for [TimelineScreen].
class TimelineFilterBar extends StatelessWidget {
  const TimelineFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
  });

  final TimelineFilter filter;
  final ValueChanged<TimelineFilter> onChanged;

  Future<void> _pickMood(BuildContext context) async {
    final result = await showMoodSelectionSheet(
      context,
      currentMood: filter.mood,
    );
    if (result == null) return;
    if (result.mood == null) {
      onChanged(filter.copyWith(clearMood: true));
    } else {
      onChanged(filter.copyWith(mood: result.mood));
    }
  }

  @override
  Widget build(BuildContext context) {
    final jumpLabel = filter.hasJumpMonth
        ? DateFormat('MMM yyyy').format(
            DateTime(filter.jumpYear!, filter.jumpMonth!, 1),
          )
        : null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: BreezeSpacing.lg,
        vertical: BreezeSpacing.xs,
      ),
      child: Row(
        children: [
          FilterChip(
            label: const Text('All'),
            selected: !filter.hasActiveFilters,
            showCheckmark: false,
            onSelected: (_) {
              if (!filter.hasActiveFilters) return;
              BreezeHaptics.selection();
              onChanged(const TimelineFilter());
            },
          ),
          const SizedBox(width: BreezeSpacing.sm),
          FilterChip(
            avatar: const Icon(Symbols.image, size: 16),
            label: const Text('Covers'),
            selected: filter.onlyCovers,
            onSelected: (selected) {
              BreezeHaptics.selection();
              onChanged(filter.copyWith(onlyCovers: selected));
            },
          ),
          const SizedBox(width: BreezeSpacing.sm),
          FilterChip(
            avatar: const Icon(Symbols.verified, size: 16),
            label: const Text('Done'),
            selected: filter.onlyCompleted,
            onSelected: (selected) {
              BreezeHaptics.selection();
              onChanged(filter.copyWith(onlyCompleted: selected));
            },
          ),
          const SizedBox(width: BreezeSpacing.sm),
          FilterChip(
            avatar: filter.mood == null
                ? const Icon(Symbols.wb_sunny, size: 16)
                : null,
            label: Text(
              filter.mood == null
                  ? 'Mood'
                  : '${filter.mood!.emoji} ${filter.mood!.label}',
            ),
            selected: filter.mood != null,
            onSelected: (_) => _pickMood(context),
          ),
          if (jumpLabel != null) ...[
            const SizedBox(width: BreezeSpacing.sm),
            InputChip(
              avatar: const Icon(Symbols.calendar_month, size: 16),
              label: Text('Until $jumpLabel'),
              selected: true,
              showCheckmark: false,
              deleteButtonTooltipMessage: 'Clear month jump',
              onDeleted: () {
                BreezeHaptics.selection();
                onChanged(filter.copyWith(clearJump: true));
              },
              onPressed: () {
                BreezeHaptics.selection();
                onChanged(filter.copyWith(clearJump: true));
              },
            ),
          ],
        ],
      ),
    );
  }
}
