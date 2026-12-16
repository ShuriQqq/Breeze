import 'package:flutter/services.dart';

/// Purposeful tactile haptics for Breeze interactions.
abstract final class BreezeHaptics {
  /// Subtle tap when sending an entry, toggling a checkbox, or picking a mood.
  static Future<void> lightTick() => HapticFeedback.lightImpact();

  /// Crisp selection feedback for multi-select or chip toggles.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Double-pulse celebration haptic when marking a day complete.
  static Future<void> dayCompletePulse() async {
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 140));
    await HapticFeedback.lightImpact();
  }
}
