import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';

/// Expressive Breeze brand badge matching the app launcher icon.
class BreezeLogoMark extends StatelessWidget {
  const BreezeLogoMark({
    super.key,
    this.size = 34,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final softAccent = Color.lerp(scheme.primary, scheme.primaryContainer, 0.25)!;

    return Semantics(
      label: 'Breeze logo',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [softAccent, scheme.primary],
          ),
          borderRadius: BorderRadius.circular(size * 0.34),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.22),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Symbols.air,
              size: size * 0.62,
              color: scheme.onPrimary,
              weight: 600,
            ),
            Positioned(
              top: size * 0.2,
              right: size * 0.19,
              child: Container(
                width: size * 0.16,
                height: size * 0.16,
                decoration: BoxDecoration(
                  color: colors.sunbeam,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
