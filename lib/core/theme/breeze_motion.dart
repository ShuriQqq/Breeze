import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Expressive spring physics and reusable kinetic wrappers for Breeze.
abstract final class BreezeMotion {
  /// Gentle spatial spring for cards, sheet transitions, and bubble entrances.
  static const SpringDescription spatial = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 26.0,
  );

  /// Playful bouncy spring for badges, pills, and Day Complete celebrations.
  static const SpringDescription bouncy = SpringDescription(
    mass: 0.9,
    stiffness: 380.0,
    damping: 18.0,
  );

  /// Snappy spring for button presses and quick toggles.
  static const SpringDescription snappy = SpringDescription(
    mass: 0.8,
    stiffness: 520.0,
    damping: 32.0,
  );

  /// Standard fast duration for color/opacity micro-transitions.
  static const Duration microDuration = Duration(milliseconds: 180);

  /// Standard expressive duration when curve-based animation is used.
  static const Duration expressiveDuration = Duration(milliseconds: 360);

  /// Checks system accessibility reduced-motion setting or explicit [override].
  static bool shouldReduceMotion(BuildContext context, {bool override = false}) {
    if (override) return true;
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }
}

/// Animates its child into view using a spring-driven upward slide and fade.
class BreezeSpringEntrance extends StatefulWidget {
  const BreezeSpringEntrance({
    super.key,
    required this.child,
    this.animate = true,
    this.reduceMotion = false,
    this.offsetY = 18.0,
  });

  final Widget child;
  final bool animate;
  final bool reduceMotion;
  final double offsetY;

  @override
  State<BreezeSpringEntrance> createState() => _BreezeSpringEntranceState();
}

class _BreezeSpringEntranceState extends State<BreezeSpringEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
    if (!widget.animate || widget.reduceMotion) {
      _controller.value = 1.0;
    } else {
      _controller.value = 0.0;
      _controller.animateWith(
        SpringSimulation(BreezeMotion.spatial, 0.0, 1.0, 0.5),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate ||
        BreezeMotion.shouldReduceMotion(context, override: widget.reduceMotion)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final opacity = t.clamp(0.0, 1.0);
        final dy = (1.0 - t) * widget.offsetY;
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Gives tappable chips and buttons a subtle springy press-down feel.
class BreezePressable extends StatefulWidget {
  const BreezePressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.reduceMotion = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool reduceMotion;

  @override
  State<BreezePressable> createState() => _BreezePressableState();
}

class _BreezePressableState extends State<BreezePressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (BreezeMotion.shouldReduceMotion(context, override: widget.reduceMotion)) {
      _controller.value = 1.0;
      return;
    }
    _controller.animateWith(
      SpringSimulation(BreezeMotion.snappy, _controller.value, target, 0.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null || widget.onLongPress != null
          ? (_) => _animateTo(widget.pressedScale)
          : null,
      onTapUp: (_) => _animateTo(1.0),
      onTapCancel: () => _animateTo(1.0),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _controller.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
