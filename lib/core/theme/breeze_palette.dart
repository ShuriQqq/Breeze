import 'package:flutter/material.dart';

/// Available visual palettes for Breeze.
enum BreezePaletteId {
  morningBreeze('Morning Breeze', 'Washi alabaster, airy teal & persimmon'),
  meadow('Meadow', 'Botanical moss, sunlit marigold & mint dew'),
  peachSky('Peach Sky', 'Twilight sky, sunset coral & golden hour'),
  sakuraWind('Sakura Wind', 'Blossom washi, plum rose & warm apricot'),
  dynamicColor('Dynamic Color', 'Matches your Android wallpaper');

  const BreezePaletteId(this.label, this.subtitle);

  final String label;
  final String subtitle;

  static BreezePaletteId fromStorage(String? value) {
    return BreezePaletteId.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BreezePaletteId.morningBreeze,
    );
  }
}

/// Custom semantic colors layered atop Material 3 [ColorScheme].
@immutable
class BreezeColors extends ThemeExtension<BreezeColors> {
  const BreezeColors({
    required this.streakAccent,
    required this.onStreakAccent,
    required this.sunbeam,
    required this.bubbleSurface,
    required this.bubbleSelected,
    required this.bubbleHighlight,
    required this.inkPrimary,
    required this.inkMuted,
    required this.celebrationGlow,
    required this.skyTop,
    required this.skyHorizon,
    required this.windRibbon,
    required this.pipBody,
    required this.pipWing,
    required this.pipInk,
    required this.pipBlush,
    required this.moodSunny,
    required this.moodBreezy,
    required this.moodCalm,
    required this.moodCloudy,
    required this.moodRainy,
  });

  final Color streakAccent;
  final Color onStreakAccent;
  final Color sunbeam;
  final Color bubbleSurface;
  final Color bubbleSelected;
  final Color bubbleHighlight;
  final Color inkPrimary;
  final Color inkMuted;
  final Color celebrationGlow;
  final Color skyTop;
  final Color skyHorizon;
  final Color windRibbon;
  final Color pipBody;
  final Color pipWing;
  final Color pipInk;
  final Color pipBlush;
  final Color moodSunny;
  final Color moodBreezy;
  final Color moodCalm;
  final Color moodCloudy;
  final Color moodRainy;

  static BreezeColors of(BuildContext context) {
    return Theme.of(context).extension<BreezeColors>() ??
        forPalette(BreezePaletteId.morningBreeze, Theme.of(context).brightness);
  }

  /// Preview swatch triad [primary, warmAccent, surface] for palette pickers.
  static List<Color> previewSwatches(
    BreezePaletteId palette,
    Brightness brightness, {
    ColorScheme? dynamicScheme,
  }) {
    final scheme = colorSchemeFor(
      palette,
      brightness,
      dynamicScheme: dynamicScheme,
    );
    final ext = forPalette(palette, brightness, scheme: scheme);
    return [scheme.primary, ext.streakAccent, ext.sunbeam, scheme.surface];
  }

  static ColorScheme colorSchemeFor(
    BreezePaletteId palette,
    Brightness brightness, {
    ColorScheme? dynamicScheme,
  }) {
    if (palette == BreezePaletteId.dynamicColor && dynamicScheme != null) {
      return dynamicScheme;
    }
    final resolvedPalette = palette == BreezePaletteId.dynamicColor
        ? BreezePaletteId.morningBreeze
        : palette;
    final isDark = brightness == Brightness.dark;

    switch (resolvedPalette) {
      case BreezePaletteId.morningBreeze:
        return isDark
            ? ColorScheme.fromSeed(
                seedColor: const Color(0xFF0B7E7E),
                brightness: Brightness.dark,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFF5CE0D2),
                onPrimary: const Color(0xFF052727),
                primaryContainer: const Color(0xFF133B3D),
                onPrimaryContainer: const Color(0xFFCFF7F2),
                secondary: const Color(0xFFFF9B82),
                onSecondary: const Color(0xFF391208),
                secondaryContainer: const Color(0xFF47231B),
                onSecondaryContainer: const Color(0xFFFFDBD2),
                tertiary: const Color(0xFFF6CB65),
                tertiaryContainer: const Color(0xFF3E3316),
                onTertiaryContainer: const Color(0xFFFFEDBE),
                surface: const Color(0xFF0E1518),
                surfaceContainerLowest: const Color(0xFF0A1012),
                surfaceContainerLow: const Color(0xFF141E22),
                surfaceContainer: const Color(0xFF1A262B),
                surfaceContainerHigh: const Color(0xFF223137),
                surfaceContainerHighest: const Color(0xFF2B3C44),
                onSurface: const Color(0xFFEDF3F4),
                onSurfaceVariant: const Color(0xFFA2B4BB),
                outlineVariant: const Color(0xFF2D3E45),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFF0B7E7E),
                brightness: Brightness.light,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFF0B7E7E),
                onPrimary: const Color(0xFFFAFEFE),
                primaryContainer: const Color(0xFFD5EFEA),
                onPrimaryContainer: const Color(0xFF093435),
                secondary: const Color(0xFFD9583B),
                onSecondary: const Color(0xFFFFFAF8),
                secondaryContainer: const Color(0xFFFFE2D9),
                onSecondaryContainer: const Color(0xFF4A180B),
                tertiary: const Color(0xFFE9B53B),
                tertiaryContainer: const Color(0xFFFFF0C4),
                onTertiaryContainer: const Color(0xFF3E2D06),
                surface: const Color(0xFFFAF7F0),
                surfaceContainerLowest: const Color(0xFFFFFEFB),
                surfaceContainerLow: const Color(0xFFF3EEE3),
                surfaceContainer: const Color(0xFFECE5D7),
                surfaceContainerHigh: const Color(0xFFE4DCCB),
                surfaceContainerHighest: const Color(0xFFDBD2BE),
                onSurface: const Color(0xFF162226),
                onSurfaceVariant: const Color(0xFF4B5E65),
                outlineVariant: const Color(0xFFD5CEBE),
              );

      case BreezePaletteId.meadow:
        return isDark
            ? ColorScheme.fromSeed(
                seedColor: const Color(0xFF247350),
                brightness: Brightness.dark,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFF72D9A8),
                onPrimary: const Color(0xFF06291A),
                primaryContainer: const Color(0xFF153B2A),
                onPrimaryContainer: const Color(0xFFD4F8E5),
                secondary: const Color(0xFFF4B16B),
                onSecondary: const Color(0xFF361D04),
                tertiary: const Color(0xFFB7E4C7),
                tertiaryContainer: const Color(0xFF243B2E),
                onTertiaryContainer: const Color(0xFFE0F7E8),
                surface: const Color(0xFF0D1612),
                surfaceContainerLowest: const Color(0xFF09100D),
                surfaceContainerLow: const Color(0xFF14201A),
                surfaceContainer: const Color(0xFF1B2A23),
                surfaceContainerHigh: const Color(0xFF23352C),
                surfaceContainerHighest: const Color(0xFF2C4137),
                onSurface: const Color(0xFFEEF6F0),
                onSurfaceVariant: const Color(0xFFA0B6A9),
                outlineVariant: const Color(0xFF2A3E33),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFF247350),
                brightness: Brightness.light,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFF247350),
                onPrimary: const Color(0xFFFAFEFB),
                primaryContainer: const Color(0xFFD6EFE0),
                onPrimaryContainer: const Color(0xFF0B3220),
                secondary: const Color(0xFFC96E1E),
                onSecondary: const Color(0xFFFFFBF7),
                tertiary: const Color(0xFF9AD5B1),
                tertiaryContainer: const Color(0xFFE6F6EC),
                onTertiaryContainer: const Color(0xFF123622),
                surface: const Color(0xFFF6FAF4),
                surfaceContainerLowest: const Color(0xFFFEFFFD),
                surfaceContainerLow: const Color(0xFFECF3E9),
                surfaceContainer: const Color(0xFFE3ECE0),
                surfaceContainerHigh: const Color(0xFFD8E4D5),
                surfaceContainerHighest: const Color(0xFFCDDACA),
                onSurface: const Color(0xFF16241C),
                onSurfaceVariant: const Color(0xFF495E52),
                outlineVariant: const Color(0xFFC9D7C6),
              );

      case BreezePaletteId.peachSky:
        return isDark
            ? ColorScheme.fromSeed(
                seedColor: const Color(0xFF2D639B),
                brightness: Brightness.dark,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFF8CC0F4),
                onPrimary: const Color(0xFF08213B),
                primaryContainer: const Color(0xFF1A3452),
                onPrimaryContainer: const Color(0xFFDCEBFF),
                secondary: const Color(0xFFF78E80),
                onSecondary: const Color(0xFF3C110C),
                tertiary: const Color(0xFFFFDFB0),
                tertiaryContainer: const Color(0xFF423220),
                onTertiaryContainer: const Color(0xFFFFF0D9),
                surface: const Color(0xFF111520),
                surfaceContainerLowest: const Color(0xFF0C0F18),
                surfaceContainerLow: const Color(0xFF181D2B),
                surfaceContainer: const Color(0xFF202638),
                surfaceContainerHigh: const Color(0xFF283045),
                surfaceContainerHighest: const Color(0xFF323B54),
                onSurface: const Color(0xFFF1F3FA),
                onSurfaceVariant: const Color(0xFFA7B0C4),
                outlineVariant: const Color(0xFF2E374E),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFF2D639B),
                brightness: Brightness.light,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFF2D639B),
                onPrimary: const Color(0xFFFAFCFF),
                primaryContainer: const Color(0xFFDCEBFF),
                onPrimaryContainer: const Color(0xFF0F2B4B),
                secondary: const Color(0xFFD45244),
                onSecondary: const Color(0xFFFFFAF9),
                tertiary: const Color(0xFFFFD89B),
                tertiaryContainer: const Color(0xFFFFEED4),
                onTertiaryContainer: const Color(0xFF422B0C),
                surface: const Color(0xFFFCF7F3),
                surfaceContainerLowest: const Color(0xFFFFFEFD),
                surfaceContainerLow: const Color(0xFFF5EDE6),
                surfaceContainer: const Color(0xFFEDE2D9),
                surfaceContainerHigh: const Color(0xFFE4D6CB),
                surfaceContainerHighest: const Color(0xFFDBCBC0),
                onSurface: const Color(0xFF19202C),
                onSurfaceVariant: const Color(0xFF4F596B),
                outlineVariant: const Color(0xFFD8CCC2),
              );

      case BreezePaletteId.sakuraWind:
        return isDark
            ? ColorScheme.fromSeed(
                seedColor: const Color(0xFFB8436B),
                brightness: Brightness.dark,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFFF29BB8),
                onPrimary: const Color(0xFF3E0D20),
                primaryContainer: const Color(0xFF4B1E31),
                onPrimaryContainer: const Color(0xFFFFDCE8),
                secondary: const Color(0xFFF4A278),
                onSecondary: const Color(0xFF3B1907),
                tertiary: const Color(0xFFF7D1DE),
                tertiaryContainer: const Color(0xFF3D2631),
                onTertiaryContainer: const Color(0xFFFFEBF2),
                surface: const Color(0xFF171116),
                surfaceContainerLowest: const Color(0xFF110C10),
                surfaceContainerLow: const Color(0xFF20181F),
                surfaceContainer: const Color(0xFF291F27),
                surfaceContainerHigh: const Color(0xFF332731),
                surfaceContainerHighest: const Color(0xFF3E303C),
                onSurface: const Color(0xFFF7EFF3),
                onSurfaceVariant: const Color(0xFFC0AAB6),
                outlineVariant: const Color(0xFF3D2E39),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFFB8436B),
                brightness: Brightness.light,
                dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
              ).copyWith(
                primary: const Color(0xFFA8385E),
                onPrimary: const Color(0xFFFFFAFC),
                primaryContainer: const Color(0xFFFFDCE8),
                onPrimaryContainer: const Color(0xFF461025),
                secondary: const Color(0xFFC96030),
                onSecondary: const Color(0xFFFFFBF9),
                tertiary: const Color(0xFFF6C2D4),
                tertiaryContainer: const Color(0xFFFFECF2),
                onTertiaryContainer: const Color(0xFF4B172B),
                surface: const Color(0xFFFDF7F8),
                surfaceContainerLowest: const Color(0xFFFFFEFE),
                surfaceContainerLow: const Color(0xFFF6ECEF),
                surfaceContainer: const Color(0xFFEEE1E5),
                surfaceContainerHigh: const Color(0xFFE5D5DA),
                surfaceContainerHighest: const Color(0xFFDCC8CE),
                onSurface: const Color(0xFF26181F),
                onSurfaceVariant: const Color(0xFF634E58),
                outlineVariant: const Color(0xFFDECBD2),
              );

      case BreezePaletteId.dynamicColor:
        return ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B7E7E),
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        );
    }
  }

  static BreezeColors forPalette(
    BreezePaletteId palette,
    Brightness brightness, {
    ColorScheme? scheme,
  }) {
    final isDark = brightness == Brightness.dark;
    final resolved = scheme ?? colorSchemeFor(palette, brightness);
    final Color streak;
    final Color sunbeam;
    final Color bubble;
    final Color inkPrimary;
    final Color inkMuted;
    final Color skyTop;
    final Color skyHorizon;
    final Color windRibbon;

    switch (palette) {
      case BreezePaletteId.morningBreeze:
        streak = isDark ? const Color(0xFFFF9B82) : const Color(0xFFD9583B);
        sunbeam = isDark ? const Color(0xFFF6CB65) : const Color(0xFFE9B53B);
        bubble = isDark ? const Color(0xFF172226) : const Color(0xFFFFFEFB);
        inkPrimary = resolved.onSurface;
        inkMuted = resolved.onSurfaceVariant;
        skyTop = isDark ? const Color(0xFF10242A) : const Color(0xFFDDF3F2);
        skyHorizon = isDark ? const Color(0xFF0E1518) : const Color(0xFFFAF7F0);
        windRibbon = isDark
            ? const Color(0xFF5CE0D2).withValues(alpha: 0.14)
            : const Color(0xFF0B7E7E).withValues(alpha: 0.11);
      case BreezePaletteId.meadow:
        streak = isDark ? const Color(0xFFF4B16B) : const Color(0xFFC96E1E);
        sunbeam = isDark ? const Color(0xFFB7E4C7) : const Color(0xFF9AD5B1);
        bubble = isDark ? const Color(0xFF16221C) : const Color(0xFFFEFFFD);
        inkPrimary = resolved.onSurface;
        inkMuted = resolved.onSurfaceVariant;
        skyTop = isDark ? const Color(0xFF13261D) : const Color(0xFFDDF3E5);
        skyHorizon = isDark ? const Color(0xFF0D1612) : const Color(0xFFF6FAF4);
        windRibbon = isDark
            ? const Color(0xFF72D9A8).withValues(alpha: 0.14)
            : const Color(0xFF247350).withValues(alpha: 0.11);
      case BreezePaletteId.peachSky:
        streak = isDark ? const Color(0xFFF78E80) : const Color(0xFFD45244);
        sunbeam = isDark ? const Color(0xFFFFDFB0) : const Color(0xFFFFD89B);
        bubble = isDark ? const Color(0xFF1A2030) : const Color(0xFFFFFEFD);
        inkPrimary = resolved.onSurface;
        inkMuted = resolved.onSurfaceVariant;
        skyTop = isDark ? const Color(0xFF19223B) : const Color(0xFFDFEEFF);
        skyHorizon = isDark ? const Color(0xFF111520) : const Color(0xFFFCF7F3);
        windRibbon = isDark
            ? const Color(0xFF8CC0F4).withValues(alpha: 0.14)
            : const Color(0xFF2D639B).withValues(alpha: 0.11);
      case BreezePaletteId.sakuraWind:
        streak = isDark ? const Color(0xFFF4A278) : const Color(0xFFC96030);
        sunbeam = isDark ? const Color(0xFFF7D1DE) : const Color(0xFFF6C2D4);
        bubble = isDark ? const Color(0xFF221A21) : const Color(0xFFFFFEFE);
        inkPrimary = resolved.onSurface;
        inkMuted = resolved.onSurfaceVariant;
        skyTop = isDark ? const Color(0xFF2A1826) : const Color(0xFFFFE5EE);
        skyHorizon = isDark ? const Color(0xFF171116) : const Color(0xFFFDF7F8);
        windRibbon = isDark
            ? const Color(0xFFF29BB8).withValues(alpha: 0.15)
            : const Color(0xFFA8385E).withValues(alpha: 0.11);
      case BreezePaletteId.dynamicColor:
        streak = resolved.secondary;
        sunbeam = resolved.tertiary;
        bubble = isDark
            ? resolved.surfaceContainerLow
            : resolved.surfaceContainerLowest;
        inkPrimary = resolved.onSurface;
        inkMuted = resolved.onSurfaceVariant;
        skyTop = Color.lerp(resolved.surface, resolved.primaryContainer, 0.35)!;
        skyHorizon = resolved.surface;
        windRibbon = resolved.primary.withValues(alpha: isDark ? 0.14 : 0.11);
    }

    return BreezeColors(
      streakAccent: streak,
      onStreakAccent: isDark ? const Color(0xFF2A1006) : const Color(0xFFFFFAF8),
      sunbeam: sunbeam,
      bubbleSurface: bubble,
      bubbleSelected: streak.withValues(alpha: isDark ? 0.22 : 0.14),
      bubbleHighlight: sunbeam.withValues(alpha: isDark ? 0.25 : 0.35),
      inkPrimary: inkPrimary,
      inkMuted: inkMuted,
      celebrationGlow: streak.withValues(alpha: 0.32),
      skyTop: skyTop,
      skyHorizon: skyHorizon,
      windRibbon: windRibbon,
      pipBody: isDark ? const Color(0xFFF1EDE4) : const Color(0xFFFFFCF7),
      pipWing: isDark ? const Color(0xFF8C9DA4) : const Color(0xFF7D8E95),
      pipInk: isDark ? const Color(0xFF1B2428) : const Color(0xFF243238),
      pipBlush: isDark ? const Color(0xFFFF9C88) : const Color(0xFFF58A74),
      moodSunny: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
      moodBreezy: isDark ? const Color(0xFF34D399) : const Color(0xFF0D9488),
      moodCalm: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
      moodCloudy: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
      moodRainy: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
    );
  }

  @override
  BreezeColors copyWith({
    Color? streakAccent,
    Color? onStreakAccent,
    Color? sunbeam,
    Color? bubbleSurface,
    Color? bubbleSelected,
    Color? bubbleHighlight,
    Color? inkPrimary,
    Color? inkMuted,
    Color? celebrationGlow,
    Color? skyTop,
    Color? skyHorizon,
    Color? windRibbon,
    Color? pipBody,
    Color? pipWing,
    Color? pipInk,
    Color? pipBlush,
    Color? moodSunny,
    Color? moodBreezy,
    Color? moodCalm,
    Color? moodCloudy,
    Color? moodRainy,
  }) {
    return BreezeColors(
      streakAccent: streakAccent ?? this.streakAccent,
      onStreakAccent: onStreakAccent ?? this.onStreakAccent,
      sunbeam: sunbeam ?? this.sunbeam,
      bubbleSurface: bubbleSurface ?? this.bubbleSurface,
      bubbleSelected: bubbleSelected ?? this.bubbleSelected,
      bubbleHighlight: bubbleHighlight ?? this.bubbleHighlight,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkMuted: inkMuted ?? this.inkMuted,
      celebrationGlow: celebrationGlow ?? this.celebrationGlow,
      skyTop: skyTop ?? this.skyTop,
      skyHorizon: skyHorizon ?? this.skyHorizon,
      windRibbon: windRibbon ?? this.windRibbon,
      pipBody: pipBody ?? this.pipBody,
      pipWing: pipWing ?? this.pipWing,
      pipInk: pipInk ?? this.pipInk,
      pipBlush: pipBlush ?? this.pipBlush,
      moodSunny: moodSunny ?? this.moodSunny,
      moodBreezy: moodBreezy ?? this.moodBreezy,
      moodCalm: moodCalm ?? this.moodCalm,
      moodCloudy: moodCloudy ?? this.moodCloudy,
      moodRainy: moodRainy ?? this.moodRainy,
    );
  }

  @override
  BreezeColors lerp(covariant ThemeExtension<BreezeColors>? other, double t) {
    if (other is! BreezeColors) return this;
    return BreezeColors(
      streakAccent: Color.lerp(streakAccent, other.streakAccent, t)!,
      onStreakAccent: Color.lerp(onStreakAccent, other.onStreakAccent, t)!,
      sunbeam: Color.lerp(sunbeam, other.sunbeam, t)!,
      bubbleSurface: Color.lerp(bubbleSurface, other.bubbleSurface, t)!,
      bubbleSelected: Color.lerp(bubbleSelected, other.bubbleSelected, t)!,
      bubbleHighlight: Color.lerp(bubbleHighlight, other.bubbleHighlight, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      celebrationGlow: Color.lerp(celebrationGlow, other.celebrationGlow, t)!,
      skyTop: Color.lerp(skyTop, other.skyTop, t)!,
      skyHorizon: Color.lerp(skyHorizon, other.skyHorizon, t)!,
      windRibbon: Color.lerp(windRibbon, other.windRibbon, t)!,
      pipBody: Color.lerp(pipBody, other.pipBody, t)!,
      pipWing: Color.lerp(pipWing, other.pipWing, t)!,
      pipInk: Color.lerp(pipInk, other.pipInk, t)!,
      pipBlush: Color.lerp(pipBlush, other.pipBlush, t)!,
      moodSunny: Color.lerp(moodSunny, other.moodSunny, t)!,
      moodBreezy: Color.lerp(moodBreezy, other.moodBreezy, t)!,
      moodCalm: Color.lerp(moodCalm, other.moodCalm, t)!,
      moodCloudy: Color.lerp(moodCloudy, other.moodCloudy, t)!,
      moodRainy: Color.lerp(moodRainy, other.moodRainy, t)!,
    );
  }
}
