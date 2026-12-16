import 'package:flutter/material.dart';

/// Available visual palettes for Breeze.
enum BreezePaletteId {
  morningBreeze('Morning Breeze', 'Warm alabaster, airy teal & apricot'),
  meadow('Meadow', 'Fresh sage, warm marigold & mint dew'),
  peachSky('Peach Sky', 'Clear sky, coral peach & sunlit cream'),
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
  final Color moodSunny;
  final Color moodBreezy;
  final Color moodCalm;
  final Color moodCloudy;
  final Color moodRainy;

  static BreezeColors of(BuildContext context) {
    return Theme.of(context).extension<BreezeColors>() ??
        forPalette(BreezePaletteId.morningBreeze, Theme.of(context).brightness);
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
                seedColor: const Color(0xFF0E8A8A),
                brightness: Brightness.dark,
              ).copyWith(
                primary: const Color(0xFF4FD1C5),
                onPrimary: const Color(0xFF062929),
                secondary: const Color(0xFFFF9678),
                onSecondary: const Color(0xFF3A1206),
                tertiary: const Color(0xFFFFD166),
                surface: const Color(0xFF111719),
                surfaceContainerLowest: const Color(0xFF0C1113),
                surfaceContainerLow: const Color(0xFF172023),
                surfaceContainer: const Color(0xFF1D282C),
                surfaceContainerHigh: const Color(0xFF253237),
                onSurface: const Color(0xFFF1F5F6),
                onSurfaceVariant: const Color(0xFF9FB0B7),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFF0E8A8A),
                brightness: Brightness.light,
              ).copyWith(
                primary: const Color(0xFF0E8A8A),
                onPrimary: Colors.white,
                secondary: const Color(0xFFFF7A59),
                onSecondary: Colors.white,
                tertiary: const Color(0xFFFFD166),
                surface: const Color(0xFFFBF9F5),
                surfaceContainerLowest: Colors.white,
                surfaceContainerLow: const Color(0xFFF5F1E9),
                surfaceContainer: const Color(0xFFEEE8DC),
                surfaceContainerHigh: const Color(0xFFE7DFD0),
                onSurface: const Color(0xFF1A2428),
                onSurfaceVariant: const Color(0xFF5A6B72),
              );

      case BreezePaletteId.meadow:
        return isDark
            ? ColorScheme.fromSeed(
                seedColor: const Color(0xFF2E7D5B),
                brightness: Brightness.dark,
              ).copyWith(
                primary: const Color(0xFF6CD4A4),
                onPrimary: const Color(0xFF072A1B),
                secondary: const Color(0xFFF5AD64),
                tertiary: const Color(0xFFB7E4C7),
                surface: const Color(0xFF101714),
                surfaceContainerLow: const Color(0xFF17211C),
                surfaceContainer: const Color(0xFF1E2B24),
                surfaceContainerHigh: const Color(0xFF26362E),
                onSurface: const Color(0xFFF1F7F3),
                onSurfaceVariant: const Color(0xFFA2B5AA),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFF2E7D5B),
                brightness: Brightness.light,
              ).copyWith(
                primary: const Color(0xFF2E7D5B),
                onPrimary: Colors.white,
                secondary: const Color(0xFFF2994A),
                onSecondary: Colors.white,
                tertiary: const Color(0xFFB7E4C7),
                surface: const Color(0xFFF7FAF7),
                surfaceContainerLow: const Color(0xFFEEF4EF),
                surfaceContainer: const Color(0xFFE5EEE7),
                surfaceContainerHigh: const Color(0xFFDCE7DE),
                onSurface: const Color(0xFF18241E),
                onSurfaceVariant: const Color(0xFF55685D),
              );

      case BreezePaletteId.peachSky:
        return isDark
            ? ColorScheme.fromSeed(
                seedColor: const Color(0xFF3A6EA5),
                brightness: Brightness.dark,
              ).copyWith(
                primary: const Color(0xFF82B6EE),
                onPrimary: const Color(0xFF0A223D),
                secondary: const Color(0xFFF5887A),
                tertiary: const Color(0xFFFFE0B5),
                surface: const Color(0xFF13161C),
                surfaceContainerLow: const Color(0xFF1B1F27),
                surfaceContainer: const Color(0xFF222833),
                surfaceContainerHigh: const Color(0xFF2B3240),
                onSurface: const Color(0xFFF5F6FA),
                onSurfaceVariant: const Color(0xFFA6AEBD),
              )
            : ColorScheme.fromSeed(
                seedColor: const Color(0xFF3A6EA5),
                brightness: Brightness.light,
              ).copyWith(
                primary: const Color(0xFF3A6EA5),
                onPrimary: Colors.white,
                secondary: const Color(0xFFF26B5B),
                onSecondary: Colors.white,
                tertiary: const Color(0xFFFFE0B5),
                surface: const Color(0xFFFDF9F6),
                surfaceContainerLow: const Color(0xFFF7F0EA),
                surfaceContainer: const Color(0xFFF0E6DE),
                surfaceContainerHigh: const Color(0xFFE8DCD2),
                onSurface: const Color(0xFF1B212C),
                onSurfaceVariant: const Color(0xFF5C6473),
              );

      case BreezePaletteId.dynamicColor:
        return ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E8A8A),
          brightness: brightness,
        );
    }
  }

  static BreezeColors forPalette(
    BreezePaletteId palette,
    Brightness brightness, {
    ColorScheme? scheme,
  }) {
    final isDark = brightness == Brightness.dark;
    final Color streak;
    final Color sunbeam;
    final Color bubble;
    final Color inkPrimary;
    final Color inkMuted;

    switch (palette) {
      case BreezePaletteId.morningBreeze:
        streak = isDark ? const Color(0xFFFF9678) : const Color(0xFFFF7A59);
        sunbeam = const Color(0xFFFFD166);
        bubble = isDark ? const Color(0xFF1A2427) : Colors.white;
        inkPrimary = isDark ? const Color(0xFFF1F5F6) : const Color(0xFF1A2428);
        inkMuted = isDark ? const Color(0xFF9FB0B7) : const Color(0xFF5A6B72);
      case BreezePaletteId.meadow:
        streak = isDark ? const Color(0xFFF5AD64) : const Color(0xFFF2994A);
        sunbeam = const Color(0xFFB7E4C7);
        bubble = isDark ? const Color(0xFF19241E) : Colors.white;
        inkPrimary = isDark ? const Color(0xFFF1F7F3) : const Color(0xFF18241E);
        inkMuted = isDark ? const Color(0xFFA2B5AA) : const Color(0xFF55685D);
      case BreezePaletteId.peachSky:
        streak = isDark ? const Color(0xFFF5887A) : const Color(0xFFF26B5B);
        sunbeam = const Color(0xFFFFE0B5);
        bubble = isDark ? const Color(0xFF1D222C) : Colors.white;
        inkPrimary = isDark ? const Color(0xFFF5F6FA) : const Color(0xFF1B212C);
        inkMuted = isDark ? const Color(0xFFA6AEBD) : const Color(0xFF5C6473);
      case BreezePaletteId.dynamicColor:
        final resolved = scheme ?? colorSchemeFor(palette, brightness);
        streak = resolved.secondary;
        sunbeam = resolved.tertiary;
        bubble = resolved.surfaceContainerLow;
        inkPrimary = resolved.onSurface;
        inkMuted = resolved.onSurfaceVariant;
    }

    return BreezeColors(
      streakAccent: streak,
      onStreakAccent: isDark ? const Color(0xFF281007) : Colors.white,
      sunbeam: sunbeam,
      bubbleSurface: bubble,
      bubbleSelected: streak.withValues(alpha: isDark ? 0.22 : 0.14),
      bubbleHighlight: sunbeam.withValues(alpha: isDark ? 0.25 : 0.35),
      inkPrimary: inkPrimary,
      inkMuted: inkMuted,
      celebrationGlow: streak.withValues(alpha: 0.35),
      moodSunny: const Color(0xFFF59E0B),
      moodBreezy: const Color(0xFF0EA5A4),
      moodCalm: const Color(0xFF3B82F6),
      moodCloudy: const Color(0xFF64748B),
      moodRainy: const Color(0xFF6366F1),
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
      moodSunny: Color.lerp(moodSunny, other.moodSunny, t)!,
      moodBreezy: Color.lerp(moodBreezy, other.moodBreezy, t)!,
      moodCalm: Color.lerp(moodCalm, other.moodCalm, t)!,
      moodCloudy: Color.lerp(moodCloudy, other.moodCloudy, t)!,
      moodRainy: Color.lerp(moodRainy, other.moodRainy, t)!,
    );
  }
}
