import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';

/// Builds kinetic Material 3 Expressive [ThemeData] for Breeze.
abstract final class BreezeTheme {
  static const String displayFontFamily = 'BricolageGrotesque';
  static const String bodyFontFamily = 'HankenGrotesk';

  /// Tabular numeric style for streak counters, stats, and timestamps.
  static const TextStyle tabularStyle = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextTheme buildTextTheme(ColorScheme scheme, BreezeColors colors) {
    final isDark = scheme.brightness == Brightness.dark;
    final bodyWeight = isDark ? FontWeight.w400 : FontWeight.w400;

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 44,
        height: 1.12,
        letterSpacing: -1.1,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      displayMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 34,
        height: 1.14,
        letterSpacing: -0.7,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      displaySmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 28,
        height: 1.16,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 26,
        height: 1.16,
        letterSpacing: -0.45,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 23,
        height: 1.18,
        letterSpacing: -0.35,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 20,
        height: 1.22,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontSize: 16.5,
        height: 1.28,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: colors.inkPrimary,
      ),
      titleSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 14.5,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 16,
        height: 1.52,
        fontWeight: bodyWeight,
        color: colors.inkPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 15,
        height: 1.5,
        fontWeight: bodyWeight,
        color: colors.inkPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 13,
        height: 1.42,
        color: colors.inkMuted,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 14,
        height: 1.22,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w700,
        color: colors.inkPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12.5,
        height: 1.25,
        letterSpacing: 0.15,
        fontWeight: FontWeight.w600,
        color: colors.inkMuted,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontSize: 12,
        height: 1.25,
        letterSpacing: 0.15,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: colors.inkMuted,
      ),
    );
  }

  static ThemeData build({
    required BreezePaletteId palette,
    required Brightness brightness,
    ColorScheme? dynamicScheme,
  }) {
    final scheme = BreezeColors.colorSchemeFor(
      palette,
      brightness,
      dynamicScheme: dynamicScheme,
    );
    final breezeColors = BreezeColors.forPalette(
      palette,
      brightness,
      scheme: scheme,
    );
    final isDark = brightness == Brightness.dark;
    final textTheme = buildTextTheme(scheme, breezeColors);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: bodyFontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      extensions: [breezeColors],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: breezeColors.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
              ),
      ),
      cardTheme: CardThemeData(
        color: breezeColors.bubbleSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BreezeRadii.card,
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.65),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.labelMedium?.copyWith(color: breezeColors.inkPrimary),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
        shape: const StadiumBorder(),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.65),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: BreezeSpacing.md,
          vertical: BreezeSpacing.xs,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered)) {
              return scheme.primary.withValues(alpha: 0.09);
            }
            if (states.contains(WidgetState.pressed)) {
              return scheme.primary.withValues(alpha: 0.16);
            }
            return null;
          }),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.5),
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(borderRadius: BreezeRadii.sheetTop),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BreezeRadii.heroCard),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: const RoundedRectangleBorder(borderRadius: BreezeRadii.medium),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.onPrimary;
          return scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.surfaceContainerHighest;
        }),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),
    );
  }
}
