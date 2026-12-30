import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/core/widgets/breeze_celebration_overlay.dart';
import 'package:breeze/core/widgets/breeze_sky_backdrop.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/search/search_screen.dart';
import 'package:breeze/features/stream/moment_detail_screen.dart';
import 'package:breeze/features/stream/widgets/day_banner_header.dart';
import 'package:breeze/features/stream/widgets/day_hero_header.dart';
import 'package:breeze/features/stream/widgets/grouped_entry_list.dart';
import 'package:breeze/features/stream/widgets/moment_card.dart';
import 'package:breeze/features/stream/widgets/mood_picker_sheet.dart';
import 'package:breeze/features/stream/widgets/stream_compose_bar.dart';
import 'package:breeze/features/stream/widgets/stream_dialogs.dart';

/// Main Daily Stream screen displaying the Banner/Date Hero and Moment Cards.
class StreamScreen extends ConsumerStatefulWidget {
  const StreamScreen({
    super.key,
    required this.initialDate,
    this.targetEntryId,
    this.requestKeyboardOnOpen = false,
  });

  static const String todayRouteName = '/today-stream';

  final DateTime initialDate;
  final String? targetEntryId;
  final bool requestKeyboardOnOpen;

  @override
  ConsumerState<StreamScreen> createState() => _StreamScreenState();
}

class _StreamScreenState extends ConsumerState<StreamScreen> {
  late DateTime _activeDate;
  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  late final ScrollController _scrollController;

  final List<StagedPhoto> _stagedPhotos = [];
  final Set<String> _animateNewBlockIds = <String>{};
  final Map<String, GlobalKey> _blockKeys = <String, GlobalKey>{};

  bool _showCelebration = false;
  bool _showCompletedBanner = false;
  Timer? _completedBannerTimer;
  Timer? _keyboardRetryTimer;
  double _lastBottomInset = 0;
  bool _pendingScrollOnKeyboard = false;
  String? _evaluatedDayKey;
  List<JournalEntry>? _lastEntriesRef;
  List<MomentBlock> _cachedBlocks = const [];

  List<MomentBlock> _blocksFor(List<JournalEntry> entries) {
    if (!identical(entries, _lastEntriesRef)) {
      _lastEntriesRef = entries;
      _cachedBlocks = MomentBlock.groupEntries(entries);
    }
    return _cachedBlocks;
  }

  String get _dayKey => DateKeyUtils.toDayKey(_activeDate);

  @override
  void initState() {
    super.initState();
    _activeDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _textController = TextEditingController();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _completedBannerTimer?.cancel();
    _keyboardRetryTimer?.cancel();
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

  void _switchDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (DateKeyUtils.isSameDay(normalized, _activeDate)) return;
    _focusNode.unfocus();
    _completedBannerTimer?.cancel();
    setState(() {
      _activeDate = normalized;
      _evaluatedDayKey = null;
      _showCompletedBanner = false;
      _animateNewBlockIds.clear();
      _blockKeys.clear();
    });
  }

  void _handleInitialDayLoaded(
    List<JournalEntry> entries,
    List<MomentBlock> blocks,
  ) {
    if (_evaluatedDayKey == _dayKey) return;
    _evaluatedDayKey = _dayKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final targetId = widget.targetEntryId;
      if (targetId != null) {
        final targetBlock = blocks
            .where((b) => b.entries.any((e) => e.id == targetId))
            .firstOrNull;
        if (targetBlock != null) {
          _openMoment(targetBlock, targetEntryId: targetId);
          return;
        }
      }

      _scrollToBottom();
      if (widget.requestKeyboardOnOpen ||
          DateKeyUtils.isToday(_activeDate) ||
          entries.isEmpty) {
        _requestKeyboardFocus(withDelayRetry: widget.requestKeyboardOnOpen);
      } else {
        _focusNode.unfocus();
      }
    });
  }

  void _requestKeyboardFocus({bool withDelayRetry = false}) {
    if (!mounted) return;
    _focusNode.requestFocus();
    unawaited(
      SystemChannels.textInput
          .invokeMethod<void>('TextInput.show')
          .catchError((_) {}),
    );
    _pendingScrollOnKeyboard = true;
    if (withDelayRetry) {
      _keyboardRetryTimer?.cancel();
      _keyboardRetryTimer = Timer(const Duration(milliseconds: 160), () {
        if (!mounted) return;
        _focusNode.requestFocus();
        unawaited(
          SystemChannels.textInput
              .invokeMethod<void>('TextInput.show')
              .catchError((_) {}),
        );
      });
    }
  }

  void _handleTodayCaptureRequest() {
    final today = DateTime.now();
    if (!DateKeyUtils.isSameDay(_activeDate, today)) {
      _switchDate(today);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _requestKeyboardFocus(withDelayRetry: true);
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _sendEntry() async {
    final body = _textController.text;
    final photos = List<StagedPhoto>.from(_stagedPhotos);
    if (body.trim().isEmpty && photos.isEmpty) return;

    _textController.clear();
    setState(() => _stagedPhotos.clear());

    final repo = ref.read(journalRepositoryProvider);
    final created = await repo.addEntry(
      dayKey: _dayKey,
      body: body,
      photos: photos,
    );

    if (!mounted) return;
    setState(() => _animateNewBlockIds.add(created.blockId));
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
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
    if (photo == null || !mounted) return;
    setState(() => _stagedPhotos.add(photo));
  }

  Future<void> _openMoodPicker(JournalDay? day) async {
    final result = await showMoodSelectionSheet(
      context,
      currentMood: day?.mood,
    );
    if (result == null) return;
    await ref.read(journalRepositoryProvider).setDayMood(_dayKey, result.mood);
  }

  Future<void> _openBannerMenu(JournalDay? day) {
    return handleDayBannerTap(
      context,
      dayKey: _dayKey,
      currentBannerPath: day?.bannerPath,
      mediaStorage: ref.read(mediaStorageProvider),
      repository: ref.read(journalRepositoryProvider),
    );
  }

  Future<void> _toggleFinish(JournalDay? day) async {
    _focusNode.unfocus();
    final currentlyCompleted = day?.isCompleted ?? false;
    final nextCompleted = !currentlyCompleted;
    if (nextCompleted) {
      unawaited(BreezeHaptics.dayCompletePulse());
    } else {
      unawaited(BreezeHaptics.lightTick());
    }

    await ref
        .read(journalRepositoryProvider)
        .setDayCompleted(_dayKey, nextCompleted);

    if (!mounted) return;
    _completedBannerTimer?.cancel();
    if (nextCompleted) {
      setState(() {
        _showCelebration = true;
        _showCompletedBanner = true;
      });
    } else {
      setState(() => _showCompletedBanner = false);
    }
  }

  void _dismissCompletedBanner() {
    _completedBannerTimer?.cancel();
    if (mounted && _showCompletedBanner) {
      setState(() => _showCompletedBanner = false);
    }
  }

  void _scheduleBannerAutoDismiss() {
    _completedBannerTimer?.cancel();
    _completedBannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _showCompletedBanner) {
        setState(() => _showCompletedBanner = false);
      }
    });
  }

  Future<void> _openDateJump() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _activeDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked != null && mounted) {
      _switchDate(picked);
    }
  }

  Future<void> _openMoment(MomentBlock block, {String? targetEntryId}) async {
    _focusNode.unfocus();
    Rect? sourceRect;
    final box =
        _blockKeys[block.blockId]?.currentContext?.findRenderObject()
            as RenderBox?;
    if (box != null && box.hasSize) {
      sourceRect = box.localToGlobal(Offset.zero) & box.size;
    }
    await Navigator.of(context).push(
      buildMomentDetailRoute(
        dayKey: block.dayKey,
        blockId: block.blockId,
        dayDate: _activeDate,
        startedAt: block.startedAt,
        initialEntries: block.entries,
        sourceRect: sourceRect,
        targetEntryId: targetEntryId,
      ),
    );
  }

  Future<void> _handleMomentLongPress(MomentBlock block) async {
    unawaited(BreezeHaptics.selection());
    final action = await showMomentCardActionsSheet(context);
    if (action == null || !mounted) return;

    switch (action) {
      case MomentCardAction.open:
        await _openMoment(block);
      case MomentCardAction.copyAll:
        final text = block.entries
            .map((e) => e.body.trim())
            .where((t) => t.isNotEmpty)
            .join('\n\n');
        if (text.isNotEmpty) {
          await Clipboard.setData(ClipboardData(text: text));
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Copied moment to clipboard')),
          );
        }
      case MomentCardAction.deleteMoment:
        final repo = ref.read(journalRepositoryProvider);
        final deleted = await repo.deleteBlock(
          block.dayKey,
          block.blockId,
          deleteMediaFiles: false,
        );
        if (deleted.isEmpty || !mounted) return;
        showUndoDeleteSnackBar(
          context,
          deleted: deleted,
          onUndo: () => unawaited(repo.restoreEntries(deleted)),
          onPermanent: repo.deleteUnreferencedMediaFiles,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(todayCaptureRequestProvider, (prev, next) {
      if (prev != null && next != prev) {
        _handleTodayCaptureRequest();
      }
    });

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    if (bottomInset > _lastBottomInset &&
        (_pendingScrollOnKeyboard || _focusNode.hasFocus)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } else if (bottomInset == 0 && _lastBottomInset > 0) {
      _pendingScrollOnKeyboard = false;
    }
    _lastBottomInset = bottomInset;

    final dayAsync = ref.watch(dayStreamProvider(_dayKey));
    final entriesAsync = ref.watch(dayEntriesStreamProvider(_dayKey));
    final themeSettings = ref.watch(themeSettingsProvider);
    final mediaStorage = ref.watch(mediaStorageProvider);

    final day = dayAsync.valueOrNull;
    final entries = entriesAsync.valueOrNull ?? const <JournalEntry>[];
    final blocks = _blocksFor(entries);

    entriesAsync.whenData((items) => _handleInitialDayLoaded(items, blocks));

    final heroHeader = DayHeroHeader(
      activeDate: _activeDate,
      day: day,
      momentCount: blocks.length,
      entryCount: entries.length,
      mediaStorage: mediaStorage,
      onBannerTap: () => _openBannerMenu(day),
      onMoodTap: () => _openMoodPicker(day),
      onFinishTap: () => _toggleFinish(day),
      onPickDateTap: _openDateJump,
    );

    return Scaffold(
      body: BreezeSkyBackdrop(
        mood: day?.mood,
        reduceMotion: themeSettings.reduceMotion,
        intensity: 0.45,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: entriesAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text('Error: $err')),
                      data: (_) => GroupedEntryList(
                        blocks: blocks,
                        heroHeader: heroHeader,
                        statusBanner:
                            (day?.isCompleted == true && _showCompletedBanner)
                                ? DayCompletedBanner(
                                    onTap: _dismissCompletedBanner,
                                  )
                                : null,
                        scrollController: _scrollController,
                        mediaStorage: mediaStorage,
                        animateNewBlockIds: _animateNewBlockIds,
                        blockKeys: _blockKeys,
                        reduceMotion: themeSettings.reduceMotion,
                        onMomentTap: _openMoment,
                        onMomentLongPress: _handleMomentLongPress,
                        onToggleCheckbox: (entry, lineIndex) {
                          ref
                              .read(journalRepositoryProvider)
                              .toggleCheckbox(entry.id, lineIndex);
                        },
                        onTagTap: (tag) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SearchScreen(initialTag: tag),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  StreamComposeBar(
                    controller: _textController,
                    focusNode: _focusNode,
                    stagedPhotos: _stagedPhotos,
                    mediaStorage: mediaStorage,
                    reduceMotion: themeSettings.reduceMotion,
                    onSend: _sendEntry,
                    onPickPhoto: _pickPhoto,
                    onRemovePhoto: (index) {
                      final removed = _stagedPhotos.removeAt(index);
                      setState(() {});
                      unawaited(
                        mediaStorage?.deleteRelativePaths(
                          [removed.relativePath],
                        ),
                      );
                    },
                  ),
                ],
              ),
              Positioned.fill(
                child: BreezeCelebrationOverlay(
                  visible: _showCelebration,
                  entryCount: entries.length,
                  reduceMotion: themeSettings.reduceMotion,
                  onFinished: () {
                    if (!mounted) return;
                    setState(() => _showCelebration = false);
                    _scheduleBannerAutoDismiss();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
