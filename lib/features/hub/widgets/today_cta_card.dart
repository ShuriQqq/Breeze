import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';

/// 3-state expressive Today CTA Card (`Start` / `Continue` / `Completed`).
class TodayCtaCard extends StatelessWidget {
  const TodayCtaCard({
    super.key,
    required this.today,
    required this.day,
    required this.entries,
    required this.mediaStorage,
    required this.onTap,
  });

  final DateTime today;
  final JournalDay? day;
  final List<JournalEntry> entries;
  final MediaStorageService? mediaStorage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isCompleted = day?.isCompleted ?? false;
    final hasEntries = entries.isNotEmpty;
    final bannerPath = day?.bannerPath;
    final bannerFile =
        bannerPath == null ? null : mediaStorage?.resolveFile(bannerPath);
    final hasBanner = bannerFile != null && bannerFile.existsSync();

    final String title;
    final String subtitle;
    final String actionLabel;
    final IconData actionIcon;

    if (isCompleted) {
      final count = entries.length;
      title = 'Today completed ✨';
      subtitle = count == 0
          ? 'Marked complete · Tap to add a late note'
          : '$count ${count == 1 ? 'thought' : 'thoughts'} saved · View or add';
      actionLabel = 'Open';
      actionIcon = Symbols.verified;
    } else if (hasEntries) {
      final latest = entries.last;
      final preview = latest.body.trim().isNotEmpty
          ? latest.body.trim().replaceAll(RegExp(r'\s+'), ' ')
          : '${latest.media.length} photo attached';
      title =
          'Continue · ${entries.length} ${entries.length == 1 ? 'thought' : 'thoughts'}';
      subtitle =
          '${DateKeyUtils.formatTimeLabel(latest.createdAt)} — $preview';
      actionLabel = 'Write';
      actionIcon = Symbols.edit;
    } else {
      title = "What's on your mind today?";
      subtitle = 'Tap to drop your first quick thought.';
      actionLabel = 'Start Today';
      actionIcon = Symbols.air;
    }

    final textColor = hasBanner
        ? Colors.white
        : (isCompleted ? colors.inkPrimary : scheme.onPrimaryContainer);
    final mutedColor = hasBanner
        ? Colors.white.withValues(alpha: 0.85)
        : (isCompleted
            ? colors.inkMuted
            : scheme.onPrimaryContainer.withValues(alpha: 0.78));

    return BreezePressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: isCompleted && !hasBanner
              ? colors.streakAccent.withValues(alpha: 0.14)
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
                      0.45,
                    )!,
                  ],
                ),
          border: isCompleted && !hasBanner
              ? Border.all(
                  color: colors.streakAccent.withValues(alpha: 0.45),
                )
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (hasBanner)
              Positioned.fill(
                child: Image.file(
                  bannerFile,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
                        Colors.black.withValues(alpha: 0.28),
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: hasBanner
                                ? Colors.black.withValues(alpha: 0.45)
                                : scheme.surface.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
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
                                      ? Colors.white
                                      : colors.inkPrimary,
                                ),
                          ),
                        ),
                      ),
                      if (day?.mood != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          day!.mood!.emoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                      const SizedBox(width: 8),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? colors.streakAccent
                              : scheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              actionIcon,
                              size: 16,
                              color: isCompleted
                                  ? colors.onStreakAccent
                                  : scheme.onPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              actionLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    fontSize: 13,
                                    color: isCompleted
                                        ? colors.onStreakAccent
                                        : scheme.onPrimary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: textColor),
                  ),
                  const SizedBox(height: 4),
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
          ],
        ),
      ),
    );
  }
}
