import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:breeze/core/theme/breeze_theme.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/shell/breeze_shell.dart';
import 'package:breeze/features/stream/stream_screen.dart';

/// Root Material 3 Expressive application widget for Breeze.
class BreezeApp extends ConsumerWidget {
  const BreezeApp({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightTheme = BreezeTheme.build(
          palette: settings.paletteId,
          brightness: Brightness.light,
          dynamicScheme: lightDynamic?.harmonized(),
        );
        final darkTheme = BreezeTheme.build(
          palette: settings.paletteId,
          brightness: Brightness.dark,
          dynamicScheme: darkDynamic?.harmonized(),
        );

        return MaterialApp(
          title: 'Breeze',
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: settings.themeMode,
          home: initialDate != null
              ? StreamScreen(initialDate: initialDate!)
              : const BreezeShell(),
        );
      },
    );
  }
}
