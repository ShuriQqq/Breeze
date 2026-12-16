import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';

/// Expressive Breeze brand badge featuring Pip inside an M3E clover emblem.
class BreezeLogoMark extends StatelessWidget {
  const BreezeLogoMark({
    super.key,
    this.size = 34,
    this.mood = PipMood.idle,
    this.animate = false,
  });

  final double size;
  final PipMood mood;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final softAccent = Color.lerp(scheme.primary, scheme.primaryContainer, 0.38)!;

    return Semantics(
      label: 'Breeze logo',
      child: Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [softAccent, scheme.primary],
          ),
          shape: BreezePolygonBorder(
            polygon: MaterialShapes.clover4Leaf,
            side: BorderSide(
              color: colors.sunbeam.withValues(alpha: 0.45),
              width: 1.0,
            ),
          ),
        ),
        child: Center(
          child: PipMascot(
            size: size * 0.84,
            mood: mood,
            interactive: false,
            animate: animate,
            decorative: true,
          ),
        ),
      ),
    );
  }
}
