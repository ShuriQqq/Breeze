import 'package:flutter/material.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/media/media_storage_service.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/features/stream/widgets/moment_card.dart';

/// Scrollable stream of [DayHeroHeader] + expandable 10-minute [MomentCard]s.
class GroupedEntryList extends StatelessWidget {
  const GroupedEntryList({
    super.key,
    required this.blocks,
    required this.heroHeader,
    required this.scrollController,
    required this.mediaStorage,
    required this.animateNewBlockIds,
    required this.blockKeys,
    required this.reduceMotion,
    required this.onMomentTap,
    required this.onMomentLongPress,
    required this.onToggleCheckbox,
    this.statusBanner,
    this.onTagTap,
  });

  final List<MomentBlock> blocks;
  final Widget heroHeader;
  final ScrollController scrollController;
  final MediaStorageService? mediaStorage;
  final Set<String> animateNewBlockIds;
  final Map<String, GlobalKey> blockKeys;
  final bool reduceMotion;
  final void Function(MomentBlock block) onMomentTap;
  final void Function(MomentBlock block) onMomentLongPress;
  final void Function(JournalEntry entry, int lineIndex) onToggleCheckbox;
  final Widget? statusBanner;
  final void Function(String tag)? onTagTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: BreezeLayout.maxReadingWidth,
        ),
        child: CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverToBoxAdapter(child: heroHeader),
            SliverToBoxAdapter(
              child: AnimatedSize(
                duration: reduceMotion
                    ? Duration.zero
                    : BreezeMotion.stateDuration,
                curve: BreezeMotion.enterCurve,
                alignment: Alignment.topCenter,
                child: statusBanner ?? const SizedBox.shrink(),
              ),
            ),
            if (blocks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _StreamEmptyState(reduceMotion: reduceMotion),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  BreezeSpacing.lg,
                  BreezeSpacing.xs,
                  BreezeSpacing.lg,
                  24,
                ),
                sliver: SliverList.builder(
                  itemCount: blocks.length,
                  itemBuilder: (context, index) {
                    final block = blocks[index];
                    final key = blockKeys.putIfAbsent(
                      block.blockId,
                      () => GlobalKey(),
                    );

                    return Padding(
                      key: key,
                      padding: EdgeInsets.only(
                        bottom: index == blocks.length - 1
                            ? 0
                            : BreezeSpacing.md,
                      ),
                      child: BreezeSpringEntrance(
                        animate: animateNewBlockIds.contains(block.blockId),
                        reduceMotion: reduceMotion,
                        child: MomentCard(
                          block: block,
                          mediaStorage: mediaStorage,
                          onTap: () => onMomentTap(block),
                          onLongPress: () => onMomentLongPress(block),
                          onToggleCheckbox: onToggleCheckbox,
                          onTagTap: onTagTap,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StreamEmptyState extends StatelessWidget {
  const _StreamEmptyState({required this.reduceMotion});

  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: BreezeSpacing.xxl,
          vertical: BreezeSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: ShapeDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.65),
                    shape: BreezePolygonBorder(
                      polygon: MaterialShapes.softBurst,
                    ),
                  ),
                ),
                PipMascot(
                  size: 76,
                  mood: PipMood.curious,
                  reduceMotion: reduceMotion,
                ),
              ],
            ),
            const SizedBox(height: BreezeSpacing.lg),
            Text(
              'A fresh page awaits',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: BreezeSpacing.xs),
            Text(
              'Capture a thought below. Rapid notes within 10 minutes gather into one moment card.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: colors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
