import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';

/// Cheerful ~2s kinetic Material Expressive overlay when marking a day complete.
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
  late final List<_BreezeParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && widget.visible) {
          widget.onFinished();
        }
      });

    final rng = math.Random(42);
    _particles = List.generate(24, (i) {
      final angle = (i / 24) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.25;
      final distance = 90.0 + rng.nextDouble() * 140.0;
      return _BreezeParticle(
        angle: angle,
        distance: distance,
        radius: 4.0 + rng.nextDouble() * 5.0,
        colorIndex: i % 3,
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
      if (reduce) {
        _controller.duration = const Duration(milliseconds: 1100);
      } else {
        _controller.duration = const Duration(milliseconds: 2000);
      }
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onFinished,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final fade = t < 0.15
              ? (t / 0.15)
              : t > 0.82
                  ? ((1.0 - t) / 0.18).clamp(0.0, 1.0)
                  : 1.0;

          final scale = reduce
              ? 1.0
              : t < 0.25
                  ? Curves.easeOutBack.transform(t / 0.25) * 1.04
                  : t < 0.4
                      ? 1.04 - 0.04 * ((t - 0.25) / 0.15)
                      : 1.0;

          return Container(
            color: scheme.surface.withValues(alpha: 0.55 * fade),
            alignment: Alignment.center,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!reduce)
                  CustomPaint(
                    size: const Size(340, 340),
                    painter: _BreezeBurstPainter(
                      progress: t,
                      fade: fade,
                      particles: _particles,
                      palette: [
                        scheme.primary,
                        colors.streakAccent,
                        colors.sunbeam,
                      ],
                    ),
                  ),
                Opacity(
                  opacity: fade,
                  child: Transform.scale(
                    scale: scale.clamp(0.7, 1.15),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 24,
                      ),
                      decoration: BoxDecoration(
                        color: colors.bubbleSurface,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: colors.streakAccent.withValues(alpha: 0.45),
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
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: colors.streakAccent.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Symbols.verified,
                              color: colors.streakAccent,
                              size: 32,
                              fill: 1,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Day Complete',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.entryCount == 1
                                ? '1 thought safely tucked away'
                                : '${widget.entryCount} thoughts safely tucked away',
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
    );
  }
}

class _BreezeParticle {
  const _BreezeParticle({
    required this.angle,
    required this.distance,
    required this.radius,
    required this.colorIndex,
  });

  final double angle;
  final double distance;
  final double radius;
  final int colorIndex;
}

class _BreezeBurstPainter extends CustomPainter {
  _BreezeBurstPainter({
    required this.progress,
    required this.fade,
    required this.particles,
    required this.palette,
  });

  final double progress;
  final double fade;
  final List<_BreezeParticle> particles;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final travel = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));

    for (final p in particles) {
      final dx = math.cos(p.angle) * p.distance * travel;
      final dy = math.sin(p.angle) * p.distance * travel - (14 * travel);
      final paint = Paint()
        ..color = palette[p.colorIndex].withValues(alpha: 0.85 * fade);
      canvas.drawCircle(
        center + Offset(dx, dy),
        p.radius * (1.0 - 0.35 * progress),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BreezeBurstPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.fade != fade;
  }
}
