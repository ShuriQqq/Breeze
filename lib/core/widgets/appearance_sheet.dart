import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/providers/app_providers.dart';

/// Shared Appearance & Palette quick-switcher sheet (plus optional cover action).
void showAppearanceSheet(
  BuildContext context, {
  VoidCallback? onBannerTap,
  bool hasBanner = false,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      return Consumer(
        builder: (context, ref, _) {
          final settings = ref.watch(themeSettingsProvider);
          final notifier = ref.read(themeSettingsProvider.notifier);
          final brightness = Theme.of(context).brightness;
          final scheme = Theme.of(context).colorScheme;
          final colors = BreezeColors.of(context);

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: BreezeSpacing.md),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) {
                      BreezeHaptics.selection();
                      notifier.setThemeMode(s.first);
                    },
                  ),
                  const SizedBox(height: BreezeSpacing.lg),
                  Text(
                    'Sky palette',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: BreezeSpacing.sm),
                  Wrap(
                    spacing: BreezeSpacing.sm,
                    runSpacing: BreezeSpacing.sm,
                    children: BreezePaletteId.values.map((id) {
                      final selected = settings.paletteId == id;
                      final swatches =
                          BreezeColors.previewSwatches(id, brightness);
                      return BreezePressable(
                        isButton: true,
                        onTap: () {
                          BreezeHaptics.selection();
                          notifier.setPalette(id);
                        },
                        child: AnimatedContainer(
                          duration: BreezeMotion.stateDuration,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? scheme.primaryContainer
                                : scheme.surfaceContainer,
                            borderRadius: BreezeRadii.medium,
                            border: Border.all(
                              color: selected
                                  ? scheme.primary
                                  : scheme.outlineVariant
                                      .withValues(alpha: 0.6),
                              width: selected ? 1.6 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _PaletteSwatchTriad(swatches: swatches),
                              const SizedBox(width: BreezeSpacing.sm),
                              Text(
                                id.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color: selected
                                          ? scheme.onPrimaryContainer
                                          : colors.inkPrimary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (onBannerTap != null) ...[
                    const SizedBox(height: BreezeSpacing.md),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Symbols.panorama),
                      title: Text(
                        hasBanner
                            ? 'Change or remove cover'
                            : 'Add daily cover',
                      ),
                      trailing: const Icon(Symbols.chevron_right),
                      onTap: () {
                        Navigator.of(context).pop();
                        onBannerTap();
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _PaletteSwatchTriad extends StatelessWidget {
  const _PaletteSwatchTriad({required this.swatches});

  final List<Color> swatches;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 16,
      child: Stack(
        children: [
          for (var i = 0; i < 3 && i < swatches.length; i++)
            Positioned(
              left: i * 7.0,
              top: 1,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: swatches[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.surface,
                    width: 1.4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
