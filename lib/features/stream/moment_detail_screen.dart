import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/stream/widgets/edit_entry_sheet.dart';
import 'package:breeze/features/stream/widgets/entry_flow_item.dart';
import 'package:breeze/features/stream/widgets/stream_compose_bar.dart';
import 'package:breeze/features/stream/widgets/stream_dialogs.dart';

/// Builds a layout-stable Material 3 Container Transform route to [MomentDetailScreen].
Route<void> buildMomentDetailRoute({
  required String dayKey,
  required String blockId,
  required DateTime dayDate,
  required DateTime startedAt,
  List<JournalEntry> initialEntries = const [],
  Rect? sourceRect,
  String? targetEntryId,
}) {
  return PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, animation, secondaryAnimation) {
      return MomentDetailScreen(
        dayKey: dayKey,
        blockId: blockId,
        dayDate: dayDate,
        startedAt: startedAt,
        initialEntries: initialEntries,
        targetEntryId: targetEntryId,
      );
    },
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (animation.status == AnimationStatus.completed) {
        return child;
      }

      final isReverse = animation.status == AnimationStatus.reverse;
      final curved = (isReverse
              ? Curves.easeInOutCubic
              : Curves.easeOutQuart)
          .transform(animation.value);

      if (sourceRect == null) {
        return FadeTransition(
          opacity: AlwaysStoppedAnimation(curved),
          child: FractionalTranslation(
            translation: Offset(0, 0.06 * (1.0 - curved)),
            child: child,
          ),
        );
      }

      final screenSize = MediaQuery.sizeOf(context);
      final currentRect = Rect.lerp(
        sourceRect,
        Offset.zero & screenSize,
        curved,
      )!;
      final radius = BorderRadius.circular(24.0 * (1.0 - curved));
      final scheme = Theme.of(context).colorScheme;
      final colors = BreezeColors.of(context);
      final bg = Color.lerp(colors.bubbleSurface, scheme.surface, curved)!;
      final contentOpacity = ((curved - 0.14) / 0.56).clamp(0.0, 1.0);

      return Stack(
        children: [
          IgnorePointer(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.30 * curved),
            ),
          ),
          Positioned.fromRect(
            rect: currentRect,
            child: ClipRRect(
              borderRadius: radius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: radius,
                  border: Border.all(
                    color: scheme.outlineVariant
                        .withValues(alpha: 0.42 * (1.0 - curved)),
                  ),
                ),
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: screenSize.width,
                  maxWidth: screenSize.width,
                  minHeight: screenSize.height,
                  maxHeight: screenSize.height,
                  child: Opacity(
                    opacity: contentOpacity,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Full-screen expanded view of one [MomentBlock] with bubble-free editorial flow.
class MomentDetailScreen extends ConsumerStatefulWidget {
  const MomentDetailScreen({
    super.key,
    required this.dayKey,
    required this.blockId,
    required this.dayDate,
    required this.startedAt,
    this.initialEntries = const [],
    this.targetEntryId,
  });

  final String dayKey;
  final String blockId;
  final DateTime dayDate;
  final DateTime startedAt;
  final List<JournalEntry> initialEntries;
  final String? targetEntryId;

  @override
  ConsumerState<MomentDetailScreen> createState() => _MomentDetailScreenState();
}

class _MomentDetailScreenState extends ConsumerState<MomentDetailScreen> {
  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  late final ScrollController _scrollController;

  final List<StagedPhoto> _stagedPhotos = [];
  final Set<String> _selectedEntryIds = <String>{};
  final Map<String, GlobalKey> _entryKeys = <String, GlobalKey>{};

  bool _isSelectionMode = false;
  String? _highlightedEntryId;
  bool _initialHandled = false;
  Timer? _highlightTimer;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _handleLoaded(List<JournalEntry> entries) {
    if (_initialHandled) return;
    _initialHandled = true;
    final targetId = widget.targetEntryId;
    if (targetId == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _entryKeys[targetId]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: 0.35,
        );
      }
      setState(() => _highlightedEntryId = targetId);
      _highlightTimer?.cancel();
      _highlightTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _highlightedEntryId = null);
      });
    });
  }

  Future<void> _sendEntry() async {
    final body = _textController.text;
    final photos = List<StagedPhoto>.from(_stagedPhotos);
    if (body.trim().isEmpty && photos.isEmpty) return;

    _textController.clear();
    setState(() => _stagedPhotos.clear());

    await ref.read(journalRepositoryProvider).addEntry(
          dayKey: widget.dayKey,
          body: body,
          photos: photos,
          targetBlockId: widget.blockId,
        );

    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final storage = ref.read(mediaStorageProvider);
    if (storage == null) return;
    final scheme = Theme.of(context).colorScheme;
    final photo = await storage.pickAndCropPhoto(
      source: source,
      toolbarColor: scheme.primary,
      toolbarWidgetColor: scheme.onPrimary,
    );
    if (photo != null && mounted) {
      setState(() => _stagedPhotos.add(photo));
    }
  }

  Future<void> _handleEntryTap(JournalEntry entry) async {
    if (!_isSelectionMode) return;
    unawaited(BreezeHaptics.selection());
    setState(() {
      if (_selectedEntryIds.contains(entry.id)) {
        _selectedEntryIds.remove(entry.id);
        if (_selectedEntryIds.isEmpty) _isSelectionMode = false;
      } else {
        _selectedEntryIds.add(entry.id);
      }
    });
  }

  Future<void> _handleEntryLongPress(
    JournalEntry entry,
    int totalInMoment,
  ) async {
    if (_isSelectionMode) {
      await _handleEntryTap(entry);
      return;
    }
    unawaited(BreezeHaptics.selection());
    final action = await showEntryActionsSheet(context, entry: entry);
    if (action == null || !mounted) return;

    final repo = ref.read(journalRepositoryProvider);
    switch (action) {
      case EntryAction.star:
        await repo.toggleEntryStar(entry.id);
      case EntryAction.edit:
        final updated = await showEditEntrySheet(
          context,
          initialBody: entry.body,
          allowEmpty: entry.media.isNotEmpty,
        );
        if (updated != null) {
          await repo.updateEntry(entry.id, updated);
        }
      case EntryAction.copy:
        await Clipboard.setData(ClipboardData(text: entry.body));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Copied thought to clipboard')),
          );
        }
      case EntryAction.selectMultiple:
        setState(() {
          _isSelectionMode = true;
          _selectedEntryIds
            ..clear()
            ..add(entry.id);
        });
      case EntryAction.delete:
        await _deleteWithUndo({entry.id}, popIfEmpty: totalInMoment <= 1);
    }
  }

  Future<void> _deleteWithUndo(
    Set<String> ids, {
    required bool popIfEmpty,
  }) async {
    if (ids.isEmpty) return;
    final repo = ref.read(journalRepositoryProvider);
    final deleted = await repo.deleteEntries(ids, deleteMediaFiles: false);
    if (deleted.isEmpty || !mounted) return;

    setState(() {
      _selectedEntryIds.removeAll(ids);
      if (_selectedEntryIds.isEmpty) _isSelectionMode = false;
    });

    showUndoDeleteSnackBar(
      context,
      deleted: deleted,
      onUndo: () => unawaited(repo.restoreEntries(deleted)),
      onPermanent: repo.deleteUnreferencedMediaFiles,
    );

    if (popIfEmpty && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _bulkCopy(List<JournalEntry> entries) async {
    final text = entries
        .where((e) => _selectedEntryIds.contains(e.id))
        .map((e) => e.body.trim())
        .where((t) => t.isNotEmpty)
        .join('\n\n');
    if (text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
    }
    if (!mounted) return;
    setState(() {
      _isSelectionMode = false;
      _selectedEntryIds.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied selected thoughts')),
    );
  }

  Future<void> _bulkDelete(int totalInMoment) async {
    final count = _selectedEntryIds.length;
    final confirmed = await confirmBulkDeleteDialog(context, count);
    if (confirmed && mounted) {
      await _deleteWithUndo(
        Set<String>.from(_selectedEntryIds),
        popIfEmpty: count >= totalInMoment,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(
      blockEntriesStreamProvider(
        (dayKey: widget.dayKey, blockId: widget.blockId),
      ),
    );
    final themeSettings = ref.watch(themeSettingsProvider);
    final mediaStorage = ref.watch(mediaStorageProvider);
    final scheme = Theme.of(context).colorScheme;
    final entries = entriesAsync.valueOrNull ?? widget.initialEntries;

    entriesAsync.whenData(_handleLoaded);

    final startedAt =
        entries.isNotEmpty ? entries.first.createdAt : widget.startedAt;
    final countLabel =
        entries.length == 1 ? '1 thought' : '${entries.length} thoughts';

    return Scaffold(
      appBar: _isSelectionMode
            ? AppBar(
                leading: IconButton(
                  tooltip: 'Cancel selection',
                  onPressed: () => setState(() {
                    _isSelectionMode = false;
                    _selectedEntryIds.clear();
                  }),
                  icon: const Icon(Symbols.close),
                ),
                title: Text('${_selectedEntryIds.length} selected'),
                actions: [
                  IconButton(
                    tooltip: 'Select all',
                    onPressed: () => setState(() {
                      _selectedEntryIds
                        ..clear()
                        ..addAll(entries.map((e) => e.id));
                    }),
                    icon: const Icon(Symbols.select_all),
                  ),
                  IconButton(
                    tooltip: 'Star selected',
                    onPressed: _selectedEntryIds.isEmpty
                        ? null
                        : () async {
                            final repo = ref.read(journalRepositoryProvider);
                            final selected = entries
                                .where((e) => _selectedEntryIds.contains(e.id))
                                .toList();
                            final allStarred = selected.isNotEmpty &&
                                selected.every((e) => e.isStarred);
                            await repo.setEntriesStarred(
                              _selectedEntryIds,
                              !allStarred,
                            );
                            if (mounted) {
                              setState(() {
                                _isSelectionMode = false;
                                _selectedEntryIds.clear();
                              });
                            }
                          },
                    icon: const Icon(Symbols.star),
                  ),
                  IconButton(
                    tooltip: 'Copy selected',
                    onPressed: _selectedEntryIds.isEmpty
                        ? null
                        : () => _bulkCopy(entries),
                    icon: const Icon(Symbols.content_copy),
                  ),
                  IconButton(
                    tooltip: 'Delete selected',
                    onPressed: _selectedEntryIds.isEmpty
                        ? null
                        : () => _bulkDelete(entries.length),
                    icon: Icon(Symbols.delete, color: scheme.error),
                  ),
                ],
              )
            : AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateKeyUtils.formatTimeLabel(startedAt),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${DateKeyUtils.formatHeaderDate(widget.dayDate)} · $countLabel',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
        body: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: BreezeLayout.maxReadingWidth,
                  ),
                  child: entriesAsync.hasError
                      ? Center(child: Text('Error: ${entriesAsync.error}'))
                      : (entriesAsync.isLoading && widget.initialEntries.isEmpty)
                          ? const Center(child: CircularProgressIndicator())
                          : ListView.separated(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(
                                vertical: BreezeSpacing.md,
                              ),
                              itemCount: entries.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                indent: 22,
                                endIndent: 22,
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.35),
                              ),
                              itemBuilder: (context, index) {
                                final entry = entries[index];
                                final prev =
                                    index > 0 ? entries[index - 1] : null;
                                final showTime = prev != null &&
                                    entry.createdAt
                                            .difference(prev.createdAt)
                                            .abs() >
                                        const Duration(minutes: 1);
                                final key = _entryKeys.putIfAbsent(
                                  entry.id,
                                  () => GlobalKey(),
                                );

                                return BreezeSpringEntrance(
                                  key: key,
                                  animate: false,
                                  reduceMotion: themeSettings.reduceMotion,
                                  child: EntryFlowItem(
                                    entry: entry,
                                    mediaStorage: mediaStorage,
                                    showTimestamp: showTime,
                                    isSelectionMode: _isSelectionMode,
                                    isSelected:
                                        _selectedEntryIds.contains(entry.id),
                                    isHighlighted:
                                        _highlightedEntryId == entry.id,
                                    onTap: () => _handleEntryTap(entry),
                                    onLongPress: () => _handleEntryLongPress(
                                      entry,
                                      entries.length,
                                    ),
                                    onToggleCheckbox: (lineIndex) {
                                      ref
                                          .read(journalRepositoryProvider)
                                          .toggleCheckbox(entry.id, lineIndex);
                                    },
                                    onTagTap: (tag) {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              SearchScreen(initialTag: tag),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                ),
              ),
            ),
            if (!_isSelectionMode)
              StreamComposeBar(
                controller: _textController,
                focusNode: _focusNode,
                stagedPhotos: _stagedPhotos,
                mediaStorage: mediaStorage,
                reduceMotion: themeSettings.reduceMotion,
                hintText: 'Add a thought…',
                onSend: _sendEntry,
                onPickPhoto: _pickPhoto,
                onRemovePhoto: (index) {
                  final removed = _stagedPhotos.removeAt(index);
                  setState(() {});
                  unawaited(
                    mediaStorage?.deleteRelativePaths([removed.relativePath]),
                  );
                },
              ),
          ],
        ),
      );
  }
}
