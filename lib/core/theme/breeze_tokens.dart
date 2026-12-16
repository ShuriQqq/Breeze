import 'package:flutter/widgets.dart';

/// 4pt spacing scale for Breeze. Use these instead of inline numeric literals.
abstract final class BreezeSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  static const EdgeInsets cardPadding = EdgeInsets.all(18);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(14);
  static const EdgeInsets pageHorizontal = EdgeInsets.symmetric(horizontal: lg);
}

/// Cohesive Material 3 Expressive corner radius vocabulary.
abstract final class BreezeRadii {
  static const double xs = 8;
  static const double sm = 14;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius heroCard = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius innerTile = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius medium = BorderRadius.all(Radius.circular(md));
  static const BorderRadius fullPill = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Adaptive window size class thresholds & reading measure caps.
abstract final class BreezeLayout {
  static const double compactBreakpoint = 720;
  static const double expandedBreakpoint = 1040;
  static const double maxReadingWidth = 720;
  static const double maxDashboardWidth = 920;
  static const double railWidth = 92;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactBreakpoint;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expandedBreakpoint;
}
