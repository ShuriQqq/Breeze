import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';

/// 3-state expressive Today postcard CTA (`Start` / `Continue` / `Completed`)
/// with Pip perched inside reacting to today's mood and status.
class TodayCtaCard extends StatelessWidget {
  const TodayCtaCard({
    super.key,
    required this.today,
    required this.day,
    required this.entries,
    required this.mediaStorage,
    required this.onTap,
    this.reduceMotion = false,
    this.embedded = false,
  });

  final DateTime today;
  final JournalDay? day;
  final List<JournalEntry> entries;
  final MediaStorageService? mediaStorage;
  final VoidCallback onTap;
  final bool reduceMotion;
  final bool embedded;

  static final RegExp _whitespaceRegExp = RegExp(r'\s+');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted = day?.isCompleted ?? false;
    final hasEntries = entries.isNotEmpty;
    final bannerPath = day?.bannerPath;
    final hasBanner = bannerPath != null &&
        (mediaStorage?.fileExistsCached(bannerPath) ?? false);
    final bannerFile = hasBanner ? mediaStorage!.resolveFile(bannerPath) : null;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final bannerCachePx = (MediaQuery.sizeOf(context).width.clamp(320.0, 960.0) * dpr).round();

    final String title;
    final String subtitle;

    if (isCompleted) {
      final count = entries.length;
      title = 'Today completed';
      subtitle = count == 0
          ? 'Marked complete · Tap to add a late note'
          : '$count ${count == 1 ? 'thought' : 'thoughts'} saved · Tap to view or add';
    } else if (hasEntries) {
      final latest = entries.last;
      final preview = latest.body.trim().isNotEmpty
          ? latest.body.trim().replaceAll(_whitespaceRegExp, ' ')
          : '${latest.media.length} photo attached';
      title =
          'Continue · ${entries.length} ${entries.length == 1 ? 'thought' : 'thoughts'}';
      subtitle =
          '${DateKeyUtils.formatTimeLabel(latest.createdAt)} · $preview';
    } else {
      title = "What's on your mind today?";
      subtitle = 'Drop a quick thought into the breeze.';
    }

    final pipMood = isCompleted
        ? PipMood.happy
        : (day?.mood != null
            ? PipMood.fromWeatherMood(day!.mood)
            : (hasEntries ? PipMood.breezy : PipMood.curious));

    final textColor = hasBanner
        ? const Color(0xFFFFFEFB)
        : (isCompleted ? colors.inkPrimary : scheme.onPrimaryContainer);
    final mutedColor = hasBanner
        ? const Color(0xFFFFFEFB).withValues(alpha: 0.88)
        : (isCompleted
            ? colors.inkMuted
            : scheme.onPrimaryContainer.withValues(alpha: 0.82));

    final borderRadius = embedded
        ? const BorderRadius.vertical(top: Radius.circular(BreezeRadii.lg))
        : BreezeRadii.card;
    final borderColor = isCompleted && !hasBanner
        ? colors.streakAccent.withValues(alpha: 0.45)
        : scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.62);

    return MergeSemantics(
      child: BreezePressable(
        reduceMotion: reduceMotion,
        isButton: true,
        pressedScale: embedded ? 0.99 : 0.97,
        focusBorderRadius: borderRadius,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: embedded ? null : BreezeRadii.card,
            color: isCompleted && !hasBanner
                ? colors.streakAccent.withValues(alpha: isDark ? 0.18 : 0.13)
                : null,
            gradient: hasBanner || isCompleted
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primaryContainer,
                      Color.lerp(
                        scheme.primaryContainer,
                        scheme.tertiaryContainer,
                        0.55,
                      )!,
                    ],
                  ),
          ),
          foregroundDecoration: embedded
              ? null
              : BoxDecoration(
                  borderRadius: BreezeRadii.card,
                  border: Border.all(color: borderColor),
                ),
          clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (hasBanner && bannerFile != null)
              Positioned.fill(
                child: Image.file(
                  bannerFile,
                  fit: BoxFit.cover,
                  cacheWidth: bannerCachePx,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              )
            else
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _PostcardWindArtPainter(
                      color: (isCompleted
                              ? colors.streakAccent
                              : scheme.primary)
                          .withValues(alpha: isDark ? 0.14 : 0.1),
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
                        const Color(0xFF0E1518).withValues(alpha: 0.44),
                        const Color(0xFF0E1518).withValues(alpha: 0.84),
                      ],
                    ),
                  ),
                ),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 228),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BreezeSpacing.md,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: hasBanner
                                ? const Color(0xFF0E1518).withValues(alpha: 0.68)
                                : scheme.surface.withValues(alpha: 0.8),
                            borderRadius: BreezeRadii.fullPill,
                          ),
                          child: Text(
                            DateKeyUtils.formatHeaderDate(today),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: hasBanner
                                      ? const Color(0xFFFFFEFB)
                                      : colors.inkPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                      if (day?.mood != null) ...[
                        const SizedBox(width: BreezeSpacing.sm),
                        BreezeMoodBadge(mood: day!.mood!, size: 30, filled: true),
                      ],
                      const Spacer(),
                      if (isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.streakAccent,
                            borderRadius: BreezeRadii.fullPill,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Symbols.verified,
                                size: 14,
                                fill: 1,
                                color: colors.onStreakAccent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Done',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: colors.onStreakAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        )
                      else
                        Icon(
                          Symbols.arrow_outward,
                          size: 18,
                          color: mutedColor,
                        ),
                    ],
                  ),
                  const SizedBox(height: BreezeSpacing.lg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(color: textColor),
                            ),
                            const SizedBox(height: BreezeSpacing.xs),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: mutedColor),
                            ),
                          ],
                        ),
                      ),
                      if (!hasBanner) ...[
                        const SizedBox(width: BreezeSpacing.sm),
                        PipMascot(
                          size: 66,
                          mood: pipMood,
                          interactive: false,
                          reduceMotion: reduceMotion,
                          decorative: true,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _PostcardWindArtPainter extends CustomPainter {
  _PostcardWindArtPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path1 = Path()
      ..moveTo(-10, size.height * 0.72)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.42,
        size.width * 0.62,
        size.height * 0.92,
        size.width + 12,
        size.height * 0.56,
      );
    final path2 = Path()
      ..moveTo(size.width * 0.15, size.height * 0.25)
      ..cubicTo(
        size.width * 0.48,
        size.height * 0.05,
        size.width * 0.74,
        size.height * 0.44,
        size.width + 8,
        size.height * 0.22,
      );

    canvas.drawPath(path1, paint);
    canvas.drawPath(path2, paint..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(covariant _PostcardWindArtPainter oldDelegate) =>
      oldDelegate.color != color;
}
