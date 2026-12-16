import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Material 3 Expressive spring physics and kinetic motion wrappers for Breeze.
abstract final class BreezeMotion {
  // ---- M3 Expressive Spatial Springs (slight playful overshoot) ----

  /// Fast spatial spring for small interactive elements (chips, toggles, press).
  static final SpringDescription expressiveFastSpatial =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 800.0,
    ratio: 0.65,
  );

  /// Default spatial spring for cards, FAB morphs, sheets, and tab pills.
  static final SpringDescription expressiveDefaultSpatial =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 380.0,
    ratio: 0.78,
  );

  /// Slow spatial spring for hero entrances and celebrations.
  static final SpringDescription expressiveSlowSpatial =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 220.0,
    ratio: 0.82,
  );

  /// Critically damped effects spring for color/opacity/shadow (no bounce).
  static final SpringDescription expressiveEffects =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 1400.0,
    ratio: 1.0,
  );

  // Backwards-compatible aliases used across Breeze widgets.
  static const SpringDescription spatial = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 25.0,
  );

  static const SpringDescription bouncy = SpringDescription(
    mass: 0.9,
    stiffness: 380.0,
    damping: 17.5,
  );

  static const SpringDescription snappy = SpringDescription(
    mass: 0.8,
    stiffness: 560.0,
    damping: 30.0,
  );

  /// Standard fast duration for color/opacity micro-transitions.
  static const Duration microDuration = Duration(milliseconds: 160);

  /// Standard in-place UI state duration.
  static const Duration stateDuration = Duration(milliseconds: 240);

  /// Expressive container enter duration.
  static const Duration expressiveDuration = Duration(milliseconds: 360);

  /// Faster exit duration (50-75% of enter).
  static const Duration exitDuration = Duration(milliseconds: 220);

  static const Curve enterCurve = Easing.emphasizedDecelerate;
  static const Curve exitCurve = Easing.emphasizedAccelerate;
  static const Curve morphCurve = Curves.easeInOutCubicEmphasized;

  /// Checks system accessibility reduced-motion setting or explicit [override].
  static bool shouldReduceMotion(BuildContext context, {bool override = false}) {
    if (override) return true;
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Creates an expressive wind-glide route preserving smooth motion & semantics.
  static Route<T> windRoute<T>(
    Widget page, {
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (shouldReduceMotion(context)) {
          return FadeTransition(opacity: animation, child: child);
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: enterCurve,
          reverseCurve: exitCurve,
        );
        final slide = Tween<Offset>(
          begin: const Offset(0.05, 0.02),
          end: Offset.zero,
        ).animate(curved);
        final scale = Tween<double>(begin: 0.96, end: 1.0).animate(curved);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

/// Animates its child into view using a spring-driven upward glide and fade.
class BreezeSpringEntrance extends StatefulWidget {
  const BreezeSpringEntrance({
    super.key,
    required this.child,
    this.animate = true,
    this.reduceMotion = false,
    this.offsetY = 18.0,
    this.delay = Duration.zero,
  });

  final Widget child;
  final bool animate;
  final bool reduceMotion;
  final double offsetY;
  final Duration delay;

  @override
  State<BreezeSpringEntrance> createState() => _BreezeSpringEntranceState();
}

class _BreezeSpringEntranceState extends State<BreezeSpringEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
    if (!widget.animate || widget.reduceMotion) {
      _controller.value = 1.0;
    } else {
      _controller.value = 0.0;
      if (widget.delay == Duration.zero) {
        _runSpring();
      } else {
        Future<void>.delayed(widget.delay, () {
          if (!_disposed && mounted) _runSpring();
        });
      }
    }
  }

  void _runSpring() {
    _controller.animateWith(
      SpringSimulation(BreezeMotion.expressiveDefaultSpatial, 0.0, 1.0, 0.6),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate ||
        BreezeMotion.shouldReduceMotion(
          context,
          override: widget.reduceMotion,
        )) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final opacity = t.clamp(0.0, 1.0);
        final dy = (1.0 - t) * widget.offsetY;
        final scale = 0.96 + (0.04 * opacity);
        return FadeTransition(
          opacity: AlwaysStoppedAnimation(opacity),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Gives tappable chips, cards, and buttons springy M3E press, desktop hover
/// lift, and full keyboard focus + Enter/Space activation.
class BreezePressable extends StatefulWidget {
  const BreezePressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.hoverScale = 1.015,
    this.reduceMotion = false,
    this.cursor,
    this.semanticLabel,
    this.isButton = false,
    this.selected,
    this.focusBorderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final double hoverScale;
  final bool reduceMotion;
  final MouseCursor? cursor;
  final String? semanticLabel;
  final bool isButton;
  final bool? selected;
  final BorderRadius? focusBorderRadius;

  @override
  State<BreezePressable> createState() => _BreezePressableState();
}

class _BreezePressableState extends State<BreezePressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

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

  void _syncTarget() {
    if (!_interactive) return;
    final target = _pressed
        ? widget.pressedScale
        : ((_hovered || _focused) ? widget.hoverScale : 1.0);
    if (BreezeMotion.shouldReduceMotion(
      context,
      override: widget.reduceMotion,
    )) {
      _controller.value = 1.0;
      return;
    }
    _controller.animateWith(
      SpringSimulation(
        BreezeMotion.expressiveFastSpatial,
        _controller.value,
        target,
        0.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget content = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _controller.value.clamp(0.85, 1.08),
          child: child,
        );
      },
      child: _focused
          ? DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius:
                    widget.focusBorderRadius ?? BorderRadius.circular(18),
                border: Border.all(color: scheme.primary, width: 2.0),
              ),
              child: widget.child,
            )
          : widget.child,
    );

    if (_interactive) {
      content = FocusableActionDetector(
        enabled: true,
        mouseCursor: widget.cursor ?? SystemMouseCursors.click,
        onShowHoverHighlight: (v) {
          _hovered = v;
          _syncTarget();
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) {
            setState(() => _focused = v);
            _syncTarget();
          }
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) {
            _pressed = true;
            _syncTarget();
          },
          onTapUp: (_) {
            _pressed = false;
            _syncTarget();
          },
          onTapCancel: () {
            _pressed = false;
            _syncTarget();
          },
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: content,
        ),
      );
    }

    if (widget.semanticLabel != null ||
        widget.isButton ||
        widget.selected != null) {
      content = Semantics(
        label: widget.semanticLabel,
        button: widget.isButton || _interactive,
        enabled: _interactive,
        selected: widget.selected,
        child: content,
      );
    }
    return content;
  }
}

/// Rolling tabular number animation for expressive streak counters and metrics.
class BreezeRollingNumber extends StatelessWidget {
  const BreezeRollingNumber({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.maxLines = 1,
  });

  final int value;
  final String Function(int value) formatter;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final reduce = BreezeMotion.shouldReduceMotion(context);
    if (reduce) {
      return Text(
        formatter(value),
        maxLines: maxLines,
        softWrap: false,
        style: style,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: BreezeMotion.expressiveDuration,
      curve: BreezeMotion.enterCurve,
      builder: (context, animVal, _) {
        return Text(
          formatter(animVal.round()),
          maxLines: maxLines,
          softWrap: false,
          style: style,
        );
      },
    );
  }
}
