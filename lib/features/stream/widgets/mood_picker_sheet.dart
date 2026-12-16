import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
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

class _MoodPickerSheet extends StatefulWidget {
  const _MoodPickerSheet({
    required this.currentMood,
    required this.clearable,
    this.returnWrappedResult = false,
  });

  final WeatherMood? currentMood;
  final bool clearable;
  final bool returnWrappedResult;

  @override
  State<_MoodPickerSheet> createState() => _MoodPickerSheetState();
}

class _MoodPickerSheetState extends State<_MoodPickerSheet> {
  WeatherMood? _hoveredMood;

  void _select(BuildContext context, WeatherMood? mood) {
    BreezeHaptics.lightTick();
    if (widget.returnWrappedResult) {
      Navigator.of(context).pop(MoodSelectionResult(mood));
    } else {
      Navigator.of(context).pop(mood);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final previewMood = _hoveredMood ?? widget.currentMood;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PipMascot(
                  size: 54,
                  mood: PipMood.fromWeatherMood(previewMood),
                  interactive: false,
                  decorative: true,
                ),
                const SizedBox(width: BreezeSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How did today feel?',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Optional weather note for your day.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colors.inkMuted),
                      ),
                    ],
                  ),
                ),
                if (widget.clearable && widget.currentMood != null)
                  TextButton.icon(
                    onPressed: () => _select(context, null),
                    icon: const Icon(Symbols.close, size: 18),
                    label: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: BreezeSpacing.lg),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: WeatherMood.values.map((mood) {
                final selected = mood == widget.currentMood;
                final accent = mood.color(colors);
                return MouseRegion(
                  onEnter: (_) => setState(() => _hoveredMood = mood),
                  onExit: (_) => setState(() => _hoveredMood = null),
                  child: BreezePressable(
                    isButton: true,
                    onTap: () => _select(context, mood),
                    child: AnimatedContainer(
                      duration: BreezeMotion.stateDuration,
                      curve: BreezeMotion.enterCurve,
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.18)
                            : scheme.surfaceContainer,
                        borderRadius: BreezeRadii.fullPill,
                        border: Border.all(
                          color: selected
                              ? accent
                              : scheme.outlineVariant.withValues(alpha: 0.6),
                          width: selected ? 1.6 : 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BreezeMoodBadge(
                            mood: mood,
                            size: 32,
                            filled: selected,
                          ),
                          const SizedBox(width: BreezeSpacing.sm),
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
