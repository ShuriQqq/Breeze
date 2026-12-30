import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/shell/breeze_shell.dart';
import 'package:breeze/features/stream/stream_screen.dart';

/// Root Material 3 Expressive application widget for Breeze.
class BreezeApp extends ConsumerWidget {
  const BreezeApp({super.key, this.initialDate});

  final DateTime? initialDate;

  static final Map<(BreezePaletteId, Brightness), ThemeData> _themeCache = {};

  ThemeData _themeFor(
    BreezePaletteId palette,
    Brightness brightness, {
    ColorScheme? dynamicScheme,
  }) {
    if (palette == BreezePaletteId.dynamicColor && dynamicScheme != null) {
      return BreezeTheme.build(
        palette: palette,
        brightness: brightness,
        dynamicScheme: dynamicScheme,
      );
    }
    return _themeCache.putIfAbsent(
      (palette, brightness),
      () => BreezeTheme.build(palette: palette, brightness: brightness),
    );
  }

  Widget _buildMaterialApp({
    required ThemeData lightTheme,
    required ThemeData darkTheme,
    required ThemeMode themeMode,
  }) {
    return MaterialApp(
      title: 'Breeze',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      home: initialDate != null
          ? StreamScreen(initialDate: initialDate!)
          : const BreezeShell(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);

    if (settings.paletteId != BreezePaletteId.dynamicColor) {
      return _buildMaterialApp(
        lightTheme: _themeFor(settings.paletteId, Brightness.light),
        darkTheme: _themeFor(settings.paletteId, Brightness.dark),
        themeMode: settings.themeMode,
      );
    }

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return _buildMaterialApp(
          lightTheme: _themeFor(
            settings.paletteId,
            Brightness.light,
            dynamicScheme: lightDynamic?.harmonized(),
          ),
          darkTheme: _themeFor(
            settings.paletteId,
            Brightness.dark,
            dynamicScheme: darkDynamic?.harmonized(),
          ),
          themeMode: settings.themeMode,
        );
      },
    );
  }
}
