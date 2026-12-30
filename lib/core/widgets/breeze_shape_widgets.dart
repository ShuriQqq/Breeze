import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Scales a normalized [0..1] M3 Expressive [Path] to fit [rect] cleanly.
Path scaleNormalizedPathToRect(Path normalizedPath, Rect rect) {
  final matrix = Matrix4.diagonal3Values(rect.width, rect.height, 1.0)
    ..setTranslationRaw(rect.left, rect.top, 0.0);
  return normalizedPath.transform(matrix.storage);
}

/// First-class Flutter [OutlinedBorder] backed by a Material 3 Expressive
/// [RoundedPolygon] or an interpolated [Morph].
class BreezePolygonBorder extends OutlinedBorder {
  const BreezePolygonBorder({
    this.polygon,
    this.morph,
    this.morphProgress = 0.0,
    this.rotationDegrees = 0,
    super.side,
  }) : assert(polygon != null || morph != null);

  final RoundedPolygon? polygon;
  final Morph? morph;
  final double morphProgress;
  final int rotationDegrees;

  static final Map<(RoundedPolygon, int), Path> _normalizedPathCache = {};

  Path _buildPath(Rect rect) {
    final basePath = morph != null
        ? morph!.toPath(
            progress: morphProgress.clamp(0.0, 1.0),
            startAngle: rotationDegrees,
            rotationPivotX: 0.5,
            rotationPivotY: 0.5,
          )
        : _normalizedPathCache.putIfAbsent(
            (polygon!, rotationDegrees),
            () => polygon!.toPath(startAngle: rotationDegrees),
          );
    return scaleNormalizedPathToRect(basePath, rect);
  }

  @override
  OutlinedBorder copyWith({BorderSide? side}) {
    return BreezePolygonBorder(
      polygon: polygon,
      morph: morph,
      morphProgress: morphProgress,
      rotationDegrees: rotationDegrees,
      side: side ?? this.side,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    final inset = side.width;
    return _buildPath(inset > 0 ? rect.deflate(inset) : rect);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return _buildPath(rect);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final paint = side.toPaint();
    canvas.drawPath(_buildPath(rect.deflate(side.width / 2)), paint);
  }

  @override
  ShapeBorder scale(double t) {
    return BreezePolygonBorder(
      polygon: polygon,
      morph: morph,
      morphProgress: morphProgress,
      rotationDegrees: rotationDegrees,
      side: side.scale(t),
    );
  }
}

/// Container that spring-morphs between two Material 3 Expressive shapes when
/// [morphed] toggles, e.g. selected/active states or press interactions.
class BreezeMorphBadge extends StatefulWidget {
  const BreezeMorphBadge({
    super.key,
    required this.startShape,
    required this.endShape,
    required this.morphed,
    required this.color,
    required this.size,
    required this.child,
    this.borderSide = BorderSide.none,
    this.reduceMotion = false,
  });

  final RoundedPolygon startShape;
  final RoundedPolygon endShape;
  final bool morphed;
  final Color color;
  final double size;
  final Widget child;
  final BorderSide borderSide;
  final bool reduceMotion;

  @override
  State<BreezeMorphBadge> createState() => _BreezeMorphBadgeState();
}

class _BreezeMorphBadgeState extends State<BreezeMorphBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Morph _morph;

  @override
  void initState() {
    super.initState();
    _morph = Morph(widget.startShape, widget.endShape);
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.morphed ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant BreezeMorphBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startShape != widget.startShape ||
        oldWidget.endShape != widget.endShape) {
      _morph = Morph(widget.startShape, widget.endShape);
    }
    if (oldWidget.morphed != widget.morphed) {
      final target = widget.morphed ? 1.0 : 0.0;
      if (BreezeMotion.shouldReduceMotion(
        context,
        override: widget.reduceMotion,
      )) {
        _controller.value = target;
      } else {
        _controller.animateWith(
          SpringSimulation(
            BreezeMotion.expressiveDefaultSpatial,
            _controller.value,
            target,
            0.0,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value.clamp(0.0, 1.0);
        return AnimatedContainer(
          duration: BreezeMotion.microDuration,
          width: widget.size,
          height: widget.size,
          decoration: ShapeDecoration(
            color: widget.color,
            shape: BreezePolygonBorder(
              morph: _morph,
              morphProgress: t,
              side: widget.borderSide,
            ),
          ),
          child: Center(child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Maps each [WeatherMood] to a signature Material 3 Expressive polygon shape.
RoundedPolygon shapeForWeatherMood(WeatherMood mood) {
  return switch (mood) {
    WeatherMood.sunny => MaterialShapes.sunny,
    WeatherMood.breezy => MaterialShapes.clover4Leaf,
    WeatherMood.calm => MaterialShapes.puffy,
    WeatherMood.cloudy => MaterialShapes.cookie6Sided,
    WeatherMood.rainy => MaterialShapes.arch,
  };
}

/// Compact M3 Expressive weather mood emblem combining organic shape + mood tint.
class BreezeMoodBadge extends StatelessWidget {
  const BreezeMoodBadge({
    super.key,
    required this.mood,
    this.size = 30,
    this.filled = false,
  });

  final WeatherMood mood;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = BreezeColors.of(context);
    final accent = mood.color(colors);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      label: '${mood.label} mood',
      child: Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(
          color: filled
              ? accent.withValues(alpha: isDark ? 0.28 : 0.2)
              : accent.withValues(alpha: isDark ? 0.18 : 0.13),
          shape: BreezePolygonBorder(
            polygon: shapeForWeatherMood(mood),
            side: BorderSide(
              color: accent.withValues(alpha: filled ? 0.65 : 0.35),
              width: 1.2,
            ),
          ),
        ),
        child: Center(
          child: ExcludeSemantics(
            child: Text(
              mood.emoji,
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: size * 0.48, height: 1.0),
            ),
          ),
        ),
      ),
    );
  }
}

/// Canonical Breeze tonal surface card with hairline border and desktop hover tint.
class BreezeSurfaceCard extends StatefulWidget {
  const BreezeSurfaceCard({
    super.key,
    required this.child,
    this.padding = BreezeSpacing.cardPadding,
    this.borderRadius = BreezeRadii.card,
    this.color,
    this.borderColor,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<BreezeSurfaceCard> createState() => _BreezeSurfaceCardState();
}

class _BreezeSurfaceCardState extends State<BreezeSurfaceCard> {
  bool _hovered = false;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = widget.color ?? colors.bubbleSurface;
    final hoverColor = Color.lerp(
      baseColor,
      scheme.primary,
      isDark ? 0.06 : 0.035,
    )!;

    final card = AnimatedContainer(
      duration: BreezeMotion.microDuration,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: _hovered ? hoverColor : baseColor,
        borderRadius: widget.borderRadius,
        border: Border.all(
          color: widget.borderColor ??
              (_hovered
                  ? scheme.primary.withValues(alpha: 0.35)
                  : scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.62)),
        ),
      ),
      child: widget.child,
    );

    if (!_interactive) return card;

    return MergeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: BreezePressable(
          isButton: true,
          focusBorderRadius: widget.borderRadius,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: card,
        ),
      ),
    );
  }
}
