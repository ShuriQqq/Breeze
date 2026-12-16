import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Expressive bottom sheet to pick or clear the optional weather mood for a day.
Future<WeatherMood?> showMoodPickerSheet(
  BuildContext context, {
  WeatherMood? currentMood,
  bool clearable = true,
}) {
  return showModalBottomSheet<WeatherMood?>(
    context: context,
    showDragHandle: true,
    builder: (context) => _MoodPickerSheet(
      currentMood: currentMood,
      clearable: clearable,
    ),
  );
}

/// Sentinel wrapper so callers can distinguish "dismissed" from "cleared".
class MoodSelectionResult {
  const MoodSelectionResult(this.mood);
  final WeatherMood? mood;
}

Future<MoodSelectionResult?> showMoodSelectionSheet(
  BuildContext context, {
  WeatherMood? currentMood,
}) {
  return showModalBottomSheet<MoodSelectionResult>(
    context: context,
    showDragHandle: true,
    builder: (context) => _MoodPickerSheet(
      currentMood: currentMood,
      clearable: true,
      returnWrappedResult: true,
    ),
  );
}

class _MoodPickerSheet extends StatelessWidget {
  const _MoodPickerSheet({
    required this.currentMood,
    required this.clearable,
    this.returnWrappedResult = false,
  });

  final WeatherMood? currentMood;
  final bool clearable;
  final bool returnWrappedResult;

  void _select(BuildContext context, WeatherMood? mood) {
    BreezeHaptics.lightTick();
    if (returnWrappedResult) {
      Navigator.of(context).pop(MoodSelectionResult(mood));
    } else {
      Navigator.of(context).pop(mood);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'How did today feel?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                if (clearable && currentMood != null)
                  TextButton.icon(
                    onPressed: () => _select(context, null),
                    icon: const Icon(Symbols.close, size: 18),
                    label: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Optional — just a gentle weather note for your day.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: colors.inkMuted),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: WeatherMood.values.map((mood) {
                final selected = mood == currentMood;
                final accent = mood.color(colors);
                return BreezePressable(
                  onTap: () => _select(context, mood),
                  child: AnimatedContainer(
                    duration: BreezeMotion.microDuration,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.16)
                          : scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected
                            ? accent
                            : scheme.outlineVariant.withValues(alpha: 0.5),
                        width: selected ? 1.6 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(mood.emoji, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Text(
                          mood.label,
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                color: selected ? accent : colors.inkPrimary,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
