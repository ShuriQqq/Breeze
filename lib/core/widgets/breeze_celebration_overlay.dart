import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';

/// Cheerful ~2s kinetic Material Expressive overlay when marking a day complete,
/// featuring Pip celebrating inside a rotating M3E Sunny Burst emblem.
class BreezeCelebrationOverlay extends StatefulWidget {
  const BreezeCelebrationOverlay({
    super.key,
    required this.visible,
    required this.onFinished,
    this.entryCount = 0,
    this.reduceMotion = false,
  });

  final bool visible;
  final VoidCallback onFinished;
  final int entryCount;
  final bool reduceMotion;

  @override
  State<BreezeCelebrationOverlay> createState() =>
      _BreezeCelebrationOverlayState();
}

class _BreezeCelebrationOverlayState extends State<BreezeCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_BreezePetal> _petals;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && widget.visible) {
          widget.onFinished();
        }
      });

    final rng = math.Random(42);
    _petals = List.generate(28, (i) {
      final angle = (i / 28) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.28;
      final distance = 95.0 + rng.nextDouble() * 145.0;
      return _BreezePetal(
        angle: angle,
        distance: distance,
        radius: 4.0 + rng.nextDouble() * 5.0,
        spin: (rng.nextDouble() - 0.5) * 6.0,
        colorIndex: i % 3,
        isPetal: i.isEven,
      );
    });
  }

  @override
  void didUpdateWidget(covariant BreezeCelebrationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) {
      final reduce = BreezeMotion.shouldReduceMotion(
        context,
        override: widget.reduceMotion,
      );
      _controller.duration = reduce
          ? const Duration(milliseconds: 1100)
          : const Duration(milliseconds: 2100);
      _controller.forward(from: 0.0);
    } else if (!widget.visible && oldWidget.visible) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return const SizedBox.shrink();

    final colors = BreezeColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final reduce = BreezeMotion.shouldReduceMotion(
      context,
      override: widget.reduceMotion,
    );

    return Semantics(
      liveRegion: true,
      label: 'Day Complete',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onFinished,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final fade = t < 0.14
                ? (t / 0.14)
                : t > 0.82
                    ? ((1.0 - t) / 0.18).clamp(0.0, 1.0)
                    : 1.0;

            final scale = reduce
                ? 1.0
                : t < 0.26
                    ? Curves.easeOutBack.transform(t / 0.26) * 1.04
                    : t < 0.42
                        ? 1.04 - 0.04 * ((t - 0.26) / 0.16)
                        : 1.0;

            return Container(
              color: scheme.surface.withValues(alpha: 0.62 * fade),
              alignment: Alignment.center,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!reduce)
                    CustomPaint(
                      size: const Size(360, 360),
                      painter: _BreezeBurstPainter(
                        progress: t,
                        fade: fade,
                        petals: _petals,
                        palette: [
                          scheme.primary,
                          colors.streakAccent,
                          colors.sunbeam,
                        ],
                      ),
                    ),
                  FadeTransition(
                    opacity: AlwaysStoppedAnimation(fade),
                    child: Transform.scale(
                      scale: scale.clamp(0.75, 1.15),
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: BreezeSpacing.xxl,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: BreezeSpacing.xl,
                          vertical: BreezeSpacing.xl,
                        ),
                        decoration: BoxDecoration(
                          color: colors.bubbleSurface,
                          borderRadius: BreezeRadii.heroCard,
                          border: Border.all(
                            color: colors.streakAccent.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: colors.celebrationGlow,
                              blurRadius: 36,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.rotate(
                                  angle: reduce ? 0 : t * math.pi * 0.45,
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: ShapeDecoration(
                                      color: colors.sunbeam.withValues(
                                        alpha: 0.26,
                                      ),
                                      shape: BreezePolygonBorder(
                                        polygon: MaterialShapes.sunny,
                                        side: BorderSide(
                                          color: colors.streakAccent
                                              .withValues(alpha: 0.45),
                                          width: 1.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                PipMascot(
                                  size: 68,
                                  mood: PipMood.celebrate,
                                  interactive: false,
                                  animate: !reduce,
                                  reduceMotion: reduce,
                                  decorative: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: BreezeSpacing.md),
                            Text(
                              'Day Complete',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: BreezeSpacing.xs),
                            Text(
                              widget.entryCount == 1
                                  ? '1 thought safely carried by the breeze'
                                  : '${widget.entryCount} thoughts safely carried by the breeze',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: colors.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BreezePetal {
  const _BreezePetal({
    required this.angle,
    required this.distance,
    required this.radius,
    required this.spin,
    required this.colorIndex,
    required this.isPetal,
  });

  final double angle;
  final double distance;
  final double radius;
  final double spin;
  final int colorIndex;
  final bool isPetal;
}

class _BreezeBurstPainter extends CustomPainter {
  _BreezeBurstPainter({
    required this.progress,
    required this.fade,
    required this.petals,
    required this.palette,
  });

  final double progress;
  final double fade;
  final List<_BreezePetal> petals;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final travel = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));

    for (final p in petals) {
      final swirl = math.sin(progress * math.pi * 2) * 10.0;
      final dx = math.cos(p.angle) * p.distance * travel + swirl;
      final dy = math.sin(p.angle) * p.distance * travel - (18 * travel);
      final paint = Paint()
        ..color = palette[p.colorIndex].withValues(alpha: 0.88 * fade);
      final r = p.radius * (1.0 - 0.3 * progress);
      canvas.save();
      canvas.translate(center.dx + dx, center.dy + dy);
      canvas.rotate(p.spin * progress);
      if (p.isPetal) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2.4, height: r * 1.25),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, r, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BreezeBurstPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.fade != fade;
  }
}
