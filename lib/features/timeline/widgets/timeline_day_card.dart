import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';

/// Month & Year divider pill rendered whenever the vertical timeline crosses
/// into a different calendar month.
class TimelineMonthDivider extends StatelessWidget {
  const TimelineMonthDivider({
    super.key,
    required this.date,
    this.isFirst = false,
  });

  final DateTime date;
  final bool isFirst;

  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final label = _monthYearFormat.format(date);

    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.only(
          top: isFirst ? BreezeSpacing.xs : BreezeSpacing.lg,
          bottom: BreezeSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            const SizedBox(width: BreezeSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: BreezeSpacing.md,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BreezeRadii.fullPill,
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.inkPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
              ),
            ),
            const SizedBox(width: BreezeSpacing.md),
            Expanded(
              child: Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paired date header + expressive day postcard card for [TimelineScreen].
///
/// Mirrors the day's Stream header aesthetic (cover photo + dark scrim when set,
/// or Breeze's warm tonal sky gradient + wind line) along with mood, completion,
/// moment/thought counts, photo badge, and latest snippet.
class TimelineDayEntry extends StatelessWidget {
  const TimelineDayEntry({
    super.key,
    required this.preview,
    required this.mediaStorage,
    required this.reduceMotion,
    required this.onTap,
    this.referenceNow,
  });

  final DayPreview preview;
  final MediaStorageService? mediaStorage;
  final bool reduceMotion;
  final VoidCallback onTap;
  final DateTime? referenceNow;

  String? _relativeTag(DateTime date, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (DateKeyUtils.isSameDay(date, today)) return 'Today';
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    if (DateKeyUtils.isSameDay(date, yesterday)) return 'Yesterday';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final now = referenceNow ?? DateTime.now();
    final date = DateKeyUtils.parseDayKey(preview.day.dayKey);
    final relativeTag = _relativeTag(date, now);
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: BreezeSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                BreezeSpacing.xs,
                BreezeSpacing.xs,
                BreezeSpacing.xs,
                BreezeSpacing.sm,
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: preview.day.isCompleted
                        ? Icon(
                            Symbols.verified,
                            size: 16,
                            fill: 1,
                            color: colors.streakAccent,
                          )
                        : Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scheme.primaryContainer,
                                width: 2,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: BreezeSpacing.sm),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: BreezeSpacing.sm,
                      runSpacing: 2,
                      children: [
                        Text(
                          DateKeyUtils.formatHeaderDate(date),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          DateKeyUtils.formatHeaderSubtitle(date, now),
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: colors.inkMuted,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  if (relativeTag != null) ...[
                    const SizedBox(width: BreezeSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: relativeTag == 'Today'
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHigh,
                        borderRadius: BreezeRadii.fullPill,
                      ),
                      child: Text(
                        relativeTag,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: relativeTag == 'Today'
                                  ? scheme.onPrimaryContainer
                                  : colors.inkMuted,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _TimelinePostcard(
            preview: preview,
            date: date,
            mediaStorage: mediaStorage,
            reduceMotion: reduceMotion,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _TimelinePostcard extends StatefulWidget {
  const _TimelinePostcard({
    required this.preview,
    required this.date,
    required this.mediaStorage,
    required this.reduceMotion,
    required this.onTap,
  });

  final DayPreview preview;
  final DateTime date;
  final MediaStorageService? mediaStorage;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  State<_TimelinePostcard> createState() => _TimelinePostcardState();
}

class _TimelinePostcardState extends State<_TimelinePostcard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final day = widget.preview.day;
    final bannerPath = day.bannerPath;
    final hasBanner = bannerPath != null &&
        (widget.mediaStorage?.fileExistsCached(bannerPath) ?? false);
    final bannerFile =
        hasBanner ? widget.mediaStorage!.resolveFile(bannerPath) : null;

    final momentCount = widget.preview.momentCount;
    final entryCount = day.entryCount;
    final countsLabel = entryCount == 0
        ? (day.isCompleted ? 'Day marked done' : 'No thoughts yet')
        : '${momentCount == 1 ? '1 moment' : '$momentCount moments'} · '
            '${entryCount == 1 ? '1 thought' : '$entryCount thoughts'}';

    final titleColor =
        hasBanner ? const Color(0xFFFFFEFB) : scheme.onPrimaryContainer;
    final bodyColor = hasBanner
        ? const Color(0xFFFFFEFB).withValues(alpha: 0.90)
        : scheme.onPrimaryContainer.withValues(alpha: 0.82);

    final baseStart = scheme.primaryContainer;
    final baseEnd = Color.lerp(
      scheme.primaryContainer,
      scheme.tertiaryContainer,
      0.55,
    )!;
    final hasTopRow = day.isCompleted ||
        widget.preview.photoCount > 0 ||
        widget.preview.hasStarred ||
        day.mood != null;

    return MergeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: BreezePressable(
          reduceMotion: widget.reduceMotion,
          isButton: true,
          focusBorderRadius: BreezeRadii.heroCard,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: BreezeMotion.microDuration,
            decoration: BoxDecoration(
              borderRadius: BreezeRadii.heroCard,
              gradient: hasBanner
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _hovered
                            ? Color.lerp(baseStart, scheme.primary, 0.06)!
                            : baseStart,
                        _hovered
                            ? Color.lerp(baseEnd, scheme.primary, 0.06)!
                            : baseEnd,
                      ],
                    ),
              border: Border.all(
                color: _hovered
                    ? scheme.primary.withValues(alpha: 0.5)
                    : scheme.outlineVariant.withValues(
                        alpha: isDark ? 0.42 : 0.48,
                      ),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                if (hasBanner && bannerFile != null)
                  Positioned.fill(
                    child: Image.file(
                      bannerFile,
                      fit: BoxFit.cover,
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  )
                else
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        painter: _TimelineWindRibbonPainter(
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: isDark ? 0.1 : 0.08,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (hasBanner)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF0E1518).withValues(alpha: 0.34),
                            const Color(0xFF0E1518).withValues(alpha: 0.86),
                          ],
                          stops: const [0.0, 1.0],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasTopRow) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (day.isCompleted)
                                    _StatusBadge(
                                      icon: Symbols.verified,
                                      label: 'Done',
                                      background: colors.streakAccent,
                                      foreground: colors.onStreakAccent,
                                      filledIcon: true,
                                    ),
                                  if (widget.preview.photoCount > 0)
                                    _StatusBadge(
                                      icon: Symbols.photo_library,
                                      label:
                                          '${widget.preview.photoCount} ${widget.preview.photoCount == 1 ? 'photo' : 'photos'}',
                                      background: hasBanner
                                          ? const Color(0xFF0E1518)
                                              .withValues(alpha: 0.68)
                                          : scheme.surface
                                              .withValues(alpha: 0.78),
                                      foreground: hasBanner
                                          ? const Color(0xFFFFFEFB)
                                          : colors.inkPrimary,
                                    ),
                                  if (widget.preview.hasStarred)
                                    _StatusBadge(
                                      icon: Symbols.star,
                                      label: 'Starred',
                                      background: hasBanner
                                          ? const Color(0xFF0E1518)
                                              .withValues(alpha: 0.68)
                                          : scheme.surface
                                              .withValues(alpha: 0.78),
                                      foreground: hasBanner
                                          ? colors.sunbeam
                                          : colors.inkPrimary,
                                      filledIcon: true,
                                    ),
                                ],
                              ),
                            ),
                            if (day.mood != null) ...[
                              const SizedBox(width: BreezeSpacing.sm),
                              hasBanner
                                  ? Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0E1518)
                                            .withValues(alpha: 0.62),
                                        shape: BoxShape.circle,
                                      ),
                                      child: BreezeMoodBadge(
                                        mood: day.mood!,
                                        size: 34,
                                        filled: true,
                                      ),
                                    )
                                  : BreezeMoodBadge(
                                      mood: day.mood!,
                                      size: 36,
                                      filled: true,
                                    ),
                            ],
                          ],
                        ),
                        SizedBox(height: hasBanner ? 44 : 16),
                      ] else if (hasBanner)
                        const SizedBox(height: 64),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  countsLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(color: titleColor),
                                ),
                                if (widget.preview.latestSnippet.isNotEmpty) ...[
                                  const SizedBox(height: BreezeSpacing.xs),
                                  Text(
                                    widget.preview.latestSnippet,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: bodyColor),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: BreezeSpacing.sm),
                          ExcludeSemantics(
                            child: Icon(
                              Symbols.arrow_outward,
                              size: 18,
                              color: bodyColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.filledIcon = false,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final bool filledIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BreezeRadii.fullPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            fill: filledIcon ? 1 : 0,
            color: foreground,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _TimelineWindRibbonPainter extends CustomPainter {
  _TimelineWindRibbonPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(-12, size.height * 0.44)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.14,
        size.width * 0.62,
        size.height * 0.72,
        size.width + 12,
        size.height * 0.30,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TimelineWindRibbonPainter oldDelegate) =>
      oldDelegate.color != color;
}
