import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/appearance_sheet.dart';
import 'package:breeze/core/widgets/breeze_logo_mark.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/features/search/search_screen.dart';

/// Unified top utility bar + Banner/Date Hero for [StreamScreen].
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
        ? (MediaQuery.sizeOf(context).width >= 600 ? 208.0 : 184.0)
        : 124.0;

    final titleColor = hasBanner ? Colors.white : scheme.onPrimaryContainer;
    final subtitleColor = hasBanner
        ? Colors.white.withValues(alpha: 0.86)
        : scheme.onPrimaryContainer.withValues(alpha: 0.78);

    final canPop = Navigator.of(context).canPop();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 2),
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
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SearchScreen(),
                    ),
                  );
                },
                icon: Icon(Symbols.search, color: colors.inkMuted),
              ),
              IconButton(
                tooltip: 'Jump to date',
                visualDensity: VisualDensity.compact,
                onPressed: onPickDateTap,
                icon: Icon(Symbols.calendar_month, color: colors.inkMuted),
              ),
              IconButton(
                tooltip: 'Theme & Palette',
                visualDensity: VisualDensity.compact,
                onPressed: () => showAppearanceSheet(
                  context,
                  onBannerTap: onBannerTap,
                  hasBanner: bannerPath != null,
                ),
                icon: Icon(Symbols.palette, color: colors.inkMuted),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: GestureDetector(
            onTap: onBannerTap,
            child: AnimatedContainer(
              duration: BreezeMotion.expressiveDuration,
              curve: Curves.easeOutCubic,
              height: heroHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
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
                            0.45,
                          )!,
                        ],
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
                  else
                    Positioned(
                      right: -12,
                      top: -14,
                      child: Icon(
                        Symbols.air,
                        size: 112,
                        color: scheme.onPrimaryContainer.withValues(alpha: 0.08),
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
                              Colors.black.withValues(alpha: 0.08),
                              Colors.black.withValues(alpha: 0.64),
                            ],
                            stops: const [0.22, 1.0],
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: _HeroMoodPill(
                      mood: mood,
                      hasBanner: hasBanner,
                      onTap: onMoodTap,
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const BreezeLogoMark(size: 36),
                        const SizedBox(width: 12),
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
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: hasBanner
                ? Colors.black.withValues(alpha: 0.48)
                : (mood != null
                    ? accent.withValues(alpha: 0.16)
                    : scheme.surface.withValues(alpha: 0.72)),
            borderRadius: BorderRadius.circular(999),
          ),
          child: mood != null
              ? Text(mood!.emoji, style: const TextStyle(fontSize: 15))
              : Icon(
                  Symbols.wb_sunny,
                  size: 17,
                  color: hasBanner ? Colors.white : colors.inkPrimary,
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
        : scheme.primary.withValues(alpha: 0.12);
    final fg = isCompleted ? colors.onStreakAccent : scheme.primary;

    return BreezePressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: BreezeMotion.microDuration,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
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
            const SizedBox(width: 5),
            Text(
              isCompleted ? 'Done' : 'Finish',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    color: fg,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
