import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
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
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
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
                    onSelectionChanged: (s) => notifier.setThemeMode(s.first),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BreezePaletteId.values.map((id) {
                      return ChoiceChip(
                        label: Text(id.label),
                        selected: settings.paletteId == id,
                        onSelected: (_) => notifier.setPalette(id),
                      );
                    }).toList(),
                  ),
                  if (onBannerTap != null) ...[
                    const SizedBox(height: 10),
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
