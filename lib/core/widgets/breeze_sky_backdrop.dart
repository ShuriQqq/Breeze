import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Living anime-sky and gentle wind-ribbon atmospheric canvas.
///
/// Renders a sunlit sky horizon (light) or twilight indigo sky (dark) with
/// delicate drifting wind curves and floating sunlit motes/petals. Respects
/// [reduceMotion] and `MediaQuery.disableAnimations`.
class BreezeSkyBackdrop extends StatefulWidget {
  const BreezeSkyBackdrop({
    super.key,
    required this.child,
    this.mood,
    this.reduceMotion = false,
    this.intensity = 1.0,
  });

  final Widget child;
  final WeatherMood? mood;
  final bool reduceMotion;
  final double intensity;

  @override
  State<BreezeSkyBackdrop> createState() => _BreezeSkyBackdropState();
}

class _BreezeSkyBackdropState extends State<BreezeSkyBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant BreezeSkyBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reduceMotion != widget.reduceMotion) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduce = BreezeMotion.shouldReduceMotion(
      context,
      override: widget.reduceMotion,
    );
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final moodTint = widget.mood?.color(colors);
    final topColor = moodTint != null
        ? Color.lerp(colors.skyTop, moodTint, isDark ? 0.14 : 0.12)!
        : colors.skyTop;

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [topColor, colors.skyHorizon, scheme.surface],
                    stops: const [0.0, 0.36, 0.72],
                  ),
                ),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _AnimeWindPainter(
                        progress: _controller.value,
                        colors: colors,
                        scheme: scheme,
                        isDark: isDark,
                        intensity: widget.intensity,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AnimeWindPainter extends CustomPainter {
  _AnimeWindPainter({
    required this.progress,
    required this.colors,
    required this.scheme,
    required this.isDark,
    required this.intensity,
  });

  final double progress;
  final BreezeColors colors;
  final ColorScheme scheme;
  final bool isDark;
  final double intensity;

  static final Paint _cloudPaint = Paint();
  static final Paint _ribbonPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  static final Paint _motePaint = Paint()..style = PaintingStyle.fill;
  static final Path _ribbonPath = Path();

  @override
  void paint(Canvas canvas, Size size) {
    final tau = progress * math.pi * 2;
    final w = size.width;
    final h = math.min(size.height, 420.0);

    // 1. Painterly drifting cloud puffs near the top horizon
    _cloudPaint.color = (isDark ? scheme.primary : const Color(0xFFFFFFFF))
        .withValues(alpha: (isDark ? 0.045 : 0.42) * intensity);

    final driftA = math.sin(tau) * 18.0;
    final driftB = math.cos(tau) * 22.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.18 + driftA, h * 0.16),
        width: 190,
        height: 54,
      ),
      _cloudPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.82 + driftB, h * 0.22),
        width: 220,
        height: 62,
      ),
      _cloudPaint,
    );

    // 2. Delicate anime wind-stream ribbons sweeping across the upper sky
    _ribbonPaint.color = colors.windRibbon.withValues(
      alpha: colors.windRibbon.a * intensity,
    );

    for (var i = 0; i < 3; i++) {
      final yBase = h * (0.14 + i * 0.15);
      final wave = math.sin(tau + i * 1.7) * 14.0;
      _ribbonPath
        ..reset()
        ..moveTo(-24, yBase + wave)
        ..cubicTo(
          w * 0.28,
          yBase - 24 - wave,
          w * 0.62,
          yBase + 26 + wave,
          w + 24,
          yBase - 8 - wave * 0.6,
        );
      canvas.drawPath(_ribbonPath, _ribbonPaint);
    }

    // 3. Floating sunlit dust motes / cherry petals (starlight motes in dark)
    for (var i = 0; i < 9; i++) {
      final seed = i * 1.37;
      final xNorm = ((i / 9.0) + progress * (0.35 + (i % 3) * 0.12)) % 1.0;
      final x = xNorm * (w + 40) - 20;
      final y = (h * (0.08 + ((i * 29) % 75) / 100.0)) +
          math.sin(tau * 2 + seed) * 10.0;
      final radius = 2.0 + (i % 3) * 1.2;
      final moteColor = i.isEven ? colors.sunbeam : colors.streakAccent;
      _motePaint.color = moteColor.withValues(
        alpha: (isDark ? 0.26 : 0.34) * intensity,
      );

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tau + seed);
      if (i % 3 == 0) {
        // Tiny petal oval
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: radius * 2.5,
            height: radius * 1.3,
          ),
          _motePaint,
        );
      } else {
        canvas.drawCircle(Offset.zero, radius, _motePaint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _AnimeWindPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.colors != colors ||
        oldDelegate.isDark != isDark ||
        oldDelegate.intensity != intensity;
  }
}
