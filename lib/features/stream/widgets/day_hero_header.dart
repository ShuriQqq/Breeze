import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/appearance_sheet.dart';
import 'package:breeze/core/widgets/breeze_logo_mark.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/search/search_screen.dart';

/// Unified top utility bar + expressive Banner/Date Hero for [StreamScreen].
class DayHeroHeader extends ConsumerWidget {
  const DayHeroHeader({
    super.key,
    required this.activeDate,
    required this.day,
    required this.momentCount,
    required this.entryCount,
    required this.mediaStorage,
    required this.onBannerTap,
    required this.onMoodTap,
    required this.onFinishTap,
    required this.onPickDateTap,
  });

  final DateTime activeDate;
  final JournalDay? day;
  final int momentCount;
  final int entryCount;
  final MediaStorageService? mediaStorage;
  final VoidCallback onBannerTap;
  final VoidCallback onMoodTap;
  final VoidCallback onFinishTap;
  final VoidCallback onPickDateTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeSettings = ref.watch(themeSettingsProvider);
    final bannerPath = day?.bannerPath;
    final bannerFile =
        bannerPath == null ? null : mediaStorage?.resolveFile(bannerPath);
    final hasBanner = bannerFile != null && bannerFile.existsSync();
    final isCompleted = day?.isCompleted ?? false;
    final mood = day?.mood;

    final momentLabel = momentCount == 1 ? '1 moment' : '$momentCount moments';
    final entryLabel = entryCount == 1 ? '1 thought' : '$entryCount thoughts';
    final metaLine = entryCount == 0
        ? DateKeyUtils.formatHeaderSubtitle(activeDate)
        : '${DateKeyUtils.formatHeaderSubtitle(activeDate)} · $momentLabel · $entryLabel';

    final heroHeight = hasBanner
        ? (MediaQuery.sizeOf(context).width >= 600 ? 216.0 : 188.0)
        : 136.0;

    final titleColor =
        hasBanner ? const Color(0xFFFFFEFB) : scheme.onPrimaryContainer;
    final subtitleColor = hasBanner
        ? const Color(0xFFFFFEFB).withValues(alpha: 0.88)
        : scheme.onPrimaryContainer.withValues(alpha: 0.8);

    final pipMood = isCompleted
        ? PipMood.happy
        : (mood != null ? PipMood.fromWeatherMood(mood) : PipMood.breezy);

    final canPop = Navigator.of(context).canPop();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
          child: Row(
            children: [
              if (canPop)
                IconButton(
                  tooltip: 'Back',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Symbols.arrow_back, color: colors.inkPrimary),
                )
              else
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      'Breeze',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: colors.inkMuted,
                            letterSpacing: 0.3,
                          ),
                    ),
                  ),
                ),
              const Spacer(),
              _TopFinishChip(
                isCompleted: isCompleted,
                colors: colors,
                scheme: scheme,
                onTap: onFinishTap,
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: 'Search entries',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: const EdgeInsets.all(6),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SearchScreen(),
                    ),
                  );
                },
                icon: Icon(Symbols.search, color: colors.inkMuted, size: 21),
              ),
              IconButton(
                tooltip: 'Jump to date',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: const EdgeInsets.all(6),
                onPressed: onPickDateTap,
                icon: Icon(
                  Symbols.calendar_month,
                  color: colors.inkMuted,
                  size: 21,
                ),
              ),
              IconButton(
                tooltip: 'Theme & Palette',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                padding: const EdgeInsets.all(6),
                onPressed: () => showAppearanceSheet(
                  context,
                  onBannerTap: onBannerTap,
                  hasBanner: bannerPath != null,
                ),
                icon: Icon(Symbols.palette, color: colors.inkMuted, size: 21),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            BreezeSpacing.lg,
            2,
            BreezeSpacing.lg,
            BreezeSpacing.md,
          ),
          child: GestureDetector(
            onTap: onBannerTap,
            child: AnimatedContainer(
              duration: BreezeMotion.expressiveDuration,
              curve: BreezeMotion.enterCurve,
              height: heroHeight,
              decoration: BoxDecoration(
                borderRadius: BreezeRadii.heroCard,
                gradient: hasBanner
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
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? 0.38 : 0.45,
                  ),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasBanner)
                    Image.file(
                      bannerFile,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  else ...[
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: CustomPaint(
                          painter: _HeroWindLinesPainter(
                            color: scheme.onPrimaryContainer
                                .withValues(alpha: isDark ? 0.1 : 0.08),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 4,
                      child: PipMascot(
                        size: 62,
                        mood: pipMood,
                        reduceMotion: themeSettings.reduceMotion,
                        decorative: true,
                      ),
                    ),
                  ],
                  if (hasBanner)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF0E1518).withValues(alpha: 0.12),
                              const Color(0xFF0E1518).withValues(alpha: 0.68),
                            ],
                            stops: const [0.22, 1.0],
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _HeroMoodPill(
                      mood: mood,
                      hasBanner: hasBanner,
                      onTap: onMoodTap,
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: hasBanner ? 16 : 84,
                    bottom: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        BreezeLogoMark(size: 38, mood: pipMood),
                        const SizedBox(width: BreezeSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  DateKeyUtils.formatHeaderDate(activeDate),
                                  maxLines: 1,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(color: titleColor),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                metaLine,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: subtitleColor),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroWindLinesPainter extends CustomPainter {
  _HeroWindLinesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(-12, size.height * 0.42)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.14,
        size.width * 0.62,
        size.height * 0.65,
        size.width + 12,
        size.height * 0.28,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeroWindLinesPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _HeroMoodPill extends StatelessWidget {
  const _HeroMoodPill({
    required this.mood,
    required this.hasBanner,
    required this.onTap,
  });

  final WeatherMood? mood;
  final bool hasBanner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final accent = mood?.color(colors) ?? scheme.primary;

    return Tooltip(
      message: mood == null ? 'Set weather mood' : 'Mood: ${mood!.label}',
      child: BreezePressable(
        isButton: true,
        semanticLabel: mood == null ? 'Set weather mood' : 'Mood: ${mood!.label}',
        onTap: onTap,
        child: BreezeMorphBadge(
          startShape: MaterialShapes.circle,
          endShape: mood != null
              ? shapeForWeatherMood(mood!)
              : MaterialShapes.sunny,
          morphed: mood != null,
          size: 40,
          color: hasBanner
              ? const Color(0xFF0E1518).withValues(alpha: 0.52)
              : (mood != null
                  ? accent.withValues(alpha: 0.2)
                  : scheme.surface.withValues(alpha: 0.8)),
          borderSide: BorderSide(
            color: hasBanner
                ? const Color(0xFFFFFEFB).withValues(alpha: 0.3)
                : accent.withValues(alpha: mood != null ? 0.5 : 0.22),
            width: 1.2,
          ),
          child: mood != null
              ? Text(
                  mood!.emoji,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 16, height: 1.0),
                )
              : Icon(
                  Symbols.wb_sunny,
                  size: 18,
                  color: hasBanner
                      ? const Color(0xFFFFFEFB)
                      : colors.inkPrimary,
                ),
        ),
      ),
    );
  }
}

class _TopFinishChip extends StatelessWidget {
  const _TopFinishChip({
    required this.isCompleted,
    required this.colors,
    required this.scheme,
    required this.onTap,
  });

  final bool isCompleted;
  final BreezeColors colors;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isCompleted
        ? colors.streakAccent
        : scheme.primaryContainer.withValues(alpha: 0.85);
    final fg = isCompleted ? colors.onStreakAccent : scheme.onPrimaryContainer;

    return BreezePressable(
      isButton: true,
      semanticLabel: isCompleted ? 'Day marked done' : 'Finish day',
      onTap: onTap,
      child: AnimatedContainer(
        duration: BreezeMotion.stateDuration,
        curve: BreezeMotion.enterCurve,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BreezeRadii.fullPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCompleted ? Symbols.verified : Symbols.check_circle,
              size: 16,
              fill: isCompleted ? 1 : 0,
              color: fg,
            ),
            const SizedBox(width: 6),
            Text(
              isCompleted ? 'Done' : 'Finish',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: fg,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
