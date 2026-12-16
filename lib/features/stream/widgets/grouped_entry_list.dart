import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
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
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverToBoxAdapter(child: heroHeader),
        SliverToBoxAdapter(
          child: AnimatedSize(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: statusBanner ?? const SizedBox.shrink(),
          ),
        ),
        if (blocks.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _StreamEmptyState(),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            sliver: SliverList.builder(
              itemCount: blocks.length,
              itemBuilder: (context, index) {
                final block = blocks[index];
                final key =
                    blockKeys.putIfAbsent(block.blockId, () => GlobalKey());

                return Padding(
                  key: key,
                  padding: EdgeInsets.only(
                    bottom: index == blocks.length - 1 ? 0 : 12,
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
    );
  }
}

class _StreamEmptyState extends StatelessWidget {
  const _StreamEmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Symbols.air,
                size: 30,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'A fresh page awaits',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Capture a thought below — rapid thoughts gather into one moment card.',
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
