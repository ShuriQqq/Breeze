import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/journal_models.dart';

/// Emotional & weather states for Pip, Breeze's tiny mousy wind-bird mascot.
enum PipMood {
  idle,
  curious,
  happy,
  sunny,
  breezy,
  calm,
  cloudy,
  rainy,
  celebrate;

  static PipMood fromWeatherMood(WeatherMood? mood) {
    return switch (mood) {
      WeatherMood.sunny => PipMood.sunny,
      WeatherMood.breezy => PipMood.breezy,
      WeatherMood.calm => PipMood.calm,
      WeatherMood.cloudy => PipMood.cloudy,
      WeatherMood.rainy => PipMood.rainy,
      null => PipMood.idle,
    };
  }
}

/// Pip — a small, plump, windswept mousy bird (inspired by Hokkaido's
/// Shima-enaga & field wren) rendered in crisp anime cel-ink vector art.
///
/// Reacts to wind, blinks naturally, shifts expression by [mood], and does a
/// springy hop with wing flutter when tapped.
class PipMascot extends StatefulWidget {
  const PipMascot({
    super.key,
    this.size = 64,
    this.mood = PipMood.idle,
    this.interactive = true,
    this.animate = true,
    this.reduceMotion = false,
    this.decorative = false,
    this.semanticLabel,
    this.onTap,
  });

  final double size;
  final PipMood mood;
  final bool interactive;
  final bool animate;
  final bool reduceMotion;
  final bool decorative;
  final String? semanticLabel;
  final VoidCallback? onTap;

  @override
  State<PipMascot> createState() => _PipMascotState();
}

class _PipMascotState extends State<PipMascot> with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _hopController;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    _hopController = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbientPlayback();
  }

  @override
  void didUpdateWidget(covariant PipMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.reduceMotion != widget.reduceMotion) {
      _syncAmbientPlayback();
    }
    if (oldWidget.mood != widget.mood &&
        widget.mood == PipMood.celebrate &&
        !_shouldReduce()) {
      _triggerHop();
    }
  }

  bool _shouldReduce() {
    return !widget.animate ||
        BreezeMotion.shouldReduceMotion(
          context,
          override: widget.reduceMotion,
        );
  }

  void _syncAmbientPlayback() {
    if (_shouldReduce()) {
      _ambientController.stop();
      _ambientController.value = 0.0;
    } else if (!_ambientController.isAnimating) {
      _ambientController.repeat();
    }
  }

  void _triggerHop() {
    if (_shouldReduce()) {
      widget.onTap?.call();
      return;
    }
    BreezeHaptics.selection();
    _hopController.value = 1.0;
    _hopController.animateWith(
      SpringSimulation(BreezeMotion.bouncy, 1.0, 0.0, -3.5),
    );
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _hopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget bird = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_ambientController, _hopController]),
        builder: (context, _) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _PipBirdPainter(
              phase: _ambientController.value,
              hop: _hopController.value,
              hovered: _hovered,
              mood: widget.mood,
              colors: colors,
              scheme: scheme,
              isDark: isDark,
            ),
          );
        },
      ),
    );

    if (widget.interactive) {
      bird = FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _triggerHop();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _triggerHop,
          child: bird,
        ),
      );
    }

    if (widget.decorative) {
      return ExcludeSemantics(child: bird);
    }
    return Semantics(
      label: widget.semanticLabel ?? 'Pip the wind bird',
      button: widget.interactive,
      child: bird,
    );
  }
}

class _PipBirdPainter extends CustomPainter {
  _PipBirdPainter({
    required this.phase,
    required this.hop,
    required this.hovered,
    required this.mood,
    required this.colors,
    required this.scheme,
    required this.isDark,
  });

  final double phase;
  final double hop;
  final bool hovered;
  final PipMood mood;
  final BreezeColors colors;
  final ColorScheme scheme;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.min(w, h);
    final tau = phase * math.pi * 2;

    final gustWave = math.sin(tau * 2);
    final gentleBob = math.sin(tau) * (mood == PipMood.celebrate ? 3.2 : 1.5);
    final hopOffset = hop.clamp(-0.3, 1.4) * (s * 0.14);
    final leanAngle = (mood == PipMood.breezy ? 0.11 : 0.0) +
        (mood == PipMood.curious ? -0.08 : 0.0) +
        gustWave * (mood == PipMood.breezy ? 0.05 : 0.018);

    // Soft ground shadow (shrinks when Pip hops)
    final shadowScale = (1.0 - (hop.clamp(0.0, 1.0) * 0.35)).clamp(0.5, 1.0);
    final shadowPaint = Paint()
      ..color = colors.pipInk.withValues(alpha: isDark ? 0.28 : 0.11);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.89),
        width: s * 0.44 * shadowScale,
        height: s * 0.085 * shadowScale,
      ),
      shadowPaint,
    );

    // Optional sunny aura behind Pip
    if (mood == PipMood.sunny || mood == PipMood.celebrate) {
      final auraPaint = Paint()
        ..color = colors.sunbeam.withValues(alpha: isDark ? 0.2 : 0.26);
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.52 - hopOffset * 0.4),
        s * (0.37 + math.sin(tau) * 0.025),
        auraPaint,
      );
    }

    // Optional soft cloud cushion under Pip for cloudy mood
    if (mood == PipMood.cloudy) {
      final cloudPaint = Paint()
        ..color = scheme.surfaceContainerHighest.withValues(alpha: 0.9);
      canvas.drawCircle(Offset(w * 0.36, h * 0.80), s * 0.11, cloudPaint);
      canvas.drawCircle(Offset(w * 0.50, h * 0.82), s * 0.13, cloudPaint);
      canvas.drawCircle(Offset(w * 0.65, h * 0.80), s * 0.10, cloudPaint);
    }

    canvas.save();
    canvas.translate(w * 0.5, h * 0.56 - hopOffset + gentleBob * (s / 64));
    canvas.rotate(leanAngle);

    // Subtle breathing squash-and-stretch
    final breath = 1.0 + math.sin(tau) * 0.022;
    final stretchY = breath + hop.clamp(0.0, 1.0) * 0.07;
    final squashX = 2.0 - stretchY;
    canvas.scale(squashX, stretchY);

    final strokeWidth = (s * 0.032).clamp(1.1, 2.4);
    final inkStroke = Paint()
      ..color = colors.pipInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Delicate little feet
    final footY = s * 0.26;
    final footLift = hop.clamp(0.0, 1.0) * s * 0.04;
    final footPaint = Paint()
      ..color = colors.streakAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.032).clamp(1.1, 2.2)
      ..strokeCap = StrokeCap.round;
    for (final dx in [-s * 0.085, s * 0.085]) {
      canvas.drawLine(
        Offset(dx, footY - s * 0.03 - footLift),
        Offset(dx, footY + s * 0.045 - footLift),
        footPaint,
      );
      canvas.drawLine(
        Offset(dx - s * 0.032, footY + s * 0.045 - footLift),
        Offset(dx + s * 0.035, footY + s * 0.045 - footLift),
        footPaint,
      );
    }

    // 2. Fanned mousy tail feathers fluttering behind (left side)
    final tailFlutter = math.sin(tau * 2 + 0.8) * 0.14 + hop * 0.2;
    canvas.save();
    canvas.translate(-s * 0.24, s * 0.05);
    canvas.rotate(-0.25 + tailFlutter);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-s * 0.17, -s * 0.09, -s * 0.20, -s * 0.01)
      ..quadraticBezierTo(-s * 0.14, s * 0.07, 0, s * 0.07)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = colors.pipWing);
    canvas.drawPath(tailPath, inkStroke);
    canvas.restore();

    // 3. Plump round Shima-enaga / mousy body
    final bodyRect = Rect.fromCenter(
      center: Offset(0, s * 0.01),
      width: s * 0.58,
      height: s * 0.54,
    );
    final bodyPath = Path()..addOval(bodyRect);
    canvas.drawPath(bodyPath, Paint()..color = colors.pipBody);

    // Soft warm cel-shading on lower belly
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-s * 0.04, s * 0.22),
        width: s * 0.58,
        height: s * 0.28,
      ),
      Paint()..color = colors.pipWing.withValues(alpha: 0.14),
    );
    // Mousy soft crown cap on top-back of head
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-s * 0.08, -s * 0.23),
        width: s * 0.46,
        height: s * 0.22,
      ),
      Paint()..color = colors.pipWing.withValues(alpha: 0.34),
    );
    canvas.restore();

    // Outer cel-ink contour of body
    canvas.drawPath(bodyPath, inkStroke);

    // 4. Two bouncy wind-tousled crest feathers on top
    final crestSway = math.sin(tau * 2 - 0.5) * (s * 0.045) +
        (mood == PipMood.breezy ? s * 0.04 : 0.0);
    final crestPath = Path()
      ..moveTo(-s * 0.02, -s * 0.25)
      ..quadraticBezierTo(
        -s * 0.06 + crestSway,
        -s * 0.39,
        s * 0.04 + crestSway,
        -s * 0.36,
      )
      ..moveTo(s * 0.04, -s * 0.25)
      ..quadraticBezierTo(
        s * 0.09 + crestSway * 1.15,
        -s * 0.36,
        s * 0.15 + crestSway * 1.2,
        -s * 0.30,
      );
    canvas.drawPath(crestPath, inkStroke);

    // 5. Tucked expressive mousy wing (flaps on hover/hop/celebrate!)
    final wingFlap = (hovered ? -0.28 : 0.0) -
        (hop.clamp(0.0, 1.0) * 0.65) -
        (mood == PipMood.celebrate ? math.sin(tau * 5).abs() * 0.5 : 0.0) -
        (mood == PipMood.breezy ? math.sin(tau * 3) * 0.15 : 0.0);
    canvas.save();
    canvas.translate(-s * 0.12, s * 0.03);
    canvas.rotate(wingFlap);
    final wingPath = Path()
      ..moveTo(0, -s * 0.06)
      ..quadraticBezierTo(-s * 0.16, -s * 0.02, -s * 0.14, s * 0.11)
      ..quadraticBezierTo(-s * 0.04, s * 0.16, s * 0.06, s * 0.08)
      ..quadraticBezierTo(s * 0.08, -s * 0.02, 0, -s * 0.06)
      ..close();
    canvas.drawPath(wingPath, Paint()..color = colors.pipWing);
    canvas.drawPath(wingPath, inkStroke);
    canvas.restore();

    // 6. Anime blush cheeks
    final blushPaint = Paint()
      ..color = colors.pipBlush.withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-s * 0.02, s * 0.02),
        width: s * 0.095,
        height: s * 0.055,
      ),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.20, s * 0.015),
        width: s * 0.08,
        height: s * 0.05,
      ),
      blushPaint,
    );

    // 7. Expressive anime eyes (blink, crescent happy, serene calm, or glossy round)
    final isBlinking = phase > 0.88 && phase < 0.93;
    final eyeY = -s * 0.04;
    final leftEyeX = s * 0.035;
    final rightEyeX = s * 0.175;
    final happyEyes = mood == PipMood.sunny ||
        mood == PipMood.happy ||
        mood == PipMood.celebrate ||
        hop > 0.25;

    if (happyEyes) {
      for (final ex in [leftEyeX, rightEyeX]) {
        final arc = Path()
          ..moveTo(ex - s * 0.036, eyeY + s * 0.01)
          ..quadraticBezierTo(ex, eyeY - s * 0.042, ex + s * 0.036, eyeY + s * 0.01);
        canvas.drawPath(arc, inkStroke);
      }
    } else if (mood == PipMood.calm || isBlinking) {
      for (final ex in [leftEyeX, rightEyeX]) {
        final arc = Path()
          ..moveTo(ex - s * 0.034, eyeY)
          ..quadraticBezierTo(ex, eyeY + s * 0.025, ex + s * 0.034, eyeY);
        canvas.drawPath(arc, inkStroke);
      }
    } else {
      final eyeRadius = s * 0.041;
      final eyeFill = Paint()..color = colors.pipInk;
      final catchlight = Paint()..color = const Color(0xFFFFFFFF);
      for (final ex in [leftEyeX, rightEyeX]) {
        canvas.drawCircle(Offset(ex, eyeY), eyeRadius, eyeFill);
        canvas.drawCircle(
          Offset(ex - eyeRadius * 0.28, eyeY - eyeRadius * 0.30),
          eyeRadius * 0.36,
          catchlight,
        );
        canvas.drawCircle(
          Offset(ex + eyeRadius * 0.26, eyeY + eyeRadius * 0.26),
          eyeRadius * 0.15,
          catchlight,
        );
      }
    }

    // 8. Tiny amber-gold rounded beak
    final beakPath = Path()
      ..moveTo(s * 0.095, -s * 0.015)
      ..lineTo(s * 0.155, s * 0.012)
      ..lineTo(s * 0.095, s * 0.042)
      ..close();
    canvas.drawPath(beakPath, Paint()..color = colors.sunbeam);
    canvas.drawPath(beakPath, inkStroke);

    // 9. Mood-specific anime charms!
    if (mood == PipMood.rainy) {
      // Adorable tiny leaf umbrella over Pip's head
      final stemPaint = Paint()
        ..color = colors.pipInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.025).clamp(1.0, 1.8)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(-s * 0.14, s * 0.02),
        Offset(-s * 0.08, -s * 0.34),
        stemPaint,
      );
      final leafPath = Path()
        ..moveTo(-s * 0.28, -s * 0.28)
        ..quadraticBezierTo(-s * 0.06, -s * 0.45, s * 0.16, -s * 0.30)
        ..quadraticBezierTo(-s * 0.06, -s * 0.24, -s * 0.28, -s * 0.28)
        ..close();
      canvas.drawPath(leafPath, Paint()..color = scheme.primary);
      canvas.drawPath(leafPath, inkStroke);
    }

    canvas.restore();

    // 10. Sweeping anime wind ribbon beside Pip for breezy / idle-gust feel
    if (mood == PipMood.breezy || mood == PipMood.celebrate) {
      final ribbonPaint = Paint()
        ..color = scheme.primary.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.024).clamp(1.0, 1.8)
        ..strokeCap = StrokeCap.round;
      final drift = math.sin(tau * 2) * s * 0.04;
      final ribbon = Path()
        ..moveTo(w * 0.06, h * 0.32 + drift)
        ..quadraticBezierTo(w * 0.24, h * 0.22 + drift, w * 0.34, h * 0.30 + drift)
        ..moveTo(w * 0.72, h * 0.24 - drift)
        ..quadraticBezierTo(w * 0.88, h * 0.18 - drift, w * 0.94, h * 0.27 - drift);
      canvas.drawPath(ribbon, ribbonPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PipBirdPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.hop != hop ||
        oldDelegate.hovered != hovered ||
        oldDelegate.mood != mood ||
        oldDelegate.colors != colors ||
        oldDelegate.isDark != isDark;
  }
}
