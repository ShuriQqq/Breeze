import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/breeze_sky_backdrop.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/features/search/widgets/search_filter_bar.dart';
import 'package:breeze/features/search/widgets/search_result_card.dart';
import 'package:breeze/features/stream/stream_screen.dart';

/// Unified offline FTS5 search + composable filter discovery screen.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialTag});

  final String? initialTag;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _queryController;
  late SearchFilter _filter;
  List<EntrySearchHit> _hits = const [];
  List<int> _activeYears = const [];
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController();
    _filter = SearchFilter(tag: widget.initialTag?.toLowerCase());
    _loadYears();
    if (_filter.hasActiveFilters) {
      unawaited(_runSearch());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _loadYears() async {
    final years = await ref.read(hubRepositoryProvider).getActiveYears();
    if (mounted) setState(() => _activeYears = years);
  }

  void _onQueryChanged(String value) {
    _filter = _filter.copyWith(query: value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 90), () {
      unawaited(_runSearch());
    });
  }

  void _updateFilter(SearchFilter next) {
    setState(() => _filter = next);
    unawaited(_runSearch());
  }

  Future<void> _runSearch() async {
    if (_filter.query.trim().isEmpty && !_filter.hasActiveFilters) {
      if (mounted) {
        setState(() {
          _hits = const [];
          _isSearching = false;
        });
      }
      return;
    }

    setState(() => _isSearching = true);
    final results = await ref.read(searchRepositoryProvider).search(_filter);
    if (mounted) {
      setState(() {
        _hits = results;
        _isSearching = false;
      });
    }
  }

  void _openHit(EntrySearchHit hit) {
    final date = DateKeyUtils.parseDayKey(hit.entry.dayKey);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StreamScreen(
          initialDate: date,
          targetEntryId: hit.entry.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final tagsAsync = ref.watch(allTagsProvider);
    final themeSettings = ref.watch(themeSettingsProvider);
    final allTags = tagsAsync.valueOrNull ?? const <String>[];
    final mediaStorage = ref.watch(mediaStorageProvider);
    final isIdle = _filter.query.trim().isEmpty && !_filter.hasActiveFilters;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Padding(
          padding: const EdgeInsets.only(right: BreezeSpacing.md),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: BreezeSpacing.md),
            decoration: BoxDecoration(
              color: colors.bubbleSurface,
              borderRadius: BreezeRadii.fullPill,
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            child: TextField(
              controller: _queryController,
              autofocus: widget.initialTag == null,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search thoughts, moments…',
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                hintStyle: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: colors.inkMuted),
                suffixIcon: _queryController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear query',
                        onPressed: () {
                          _queryController.clear();
                          _updateFilter(_filter.copyWith(query: ''));
                        },
                        icon: const Icon(Symbols.close, size: 20),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
      body: BreezeSkyBackdrop(
        reduceMotion: themeSettings.reduceMotion,
        intensity: 0.35,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: BreezeLayout.maxReadingWidth,
            ),
            child: Column(
              children: [
                const SizedBox(height: BreezeSpacing.xs),
                SearchFilterBar(
                  filter: _filter,
                  allTags: allTags,
                  activeYears: _activeYears,
                  onChanged: _updateFilter,
                ),
                const SizedBox(height: BreezeSpacing.sm),
                if (_isSearching)
                  LinearProgressIndicator(
                    minHeight: 2,
                    color: scheme.primary,
                  ),
                Expanded(
                  child: isIdle
                      ? _SearchPromptState(
                          colors: colors,
                          scheme: scheme,
                          reduceMotion: themeSettings.reduceMotion,
                        )
                      : (_hits.isEmpty && !_isSearching)
                          ? _NoMatchesState(
                              colors: colors,
                              scheme: scheme,
                              reduceMotion: themeSettings.reduceMotion,
                              onClear: () {
                                _queryController.clear();
                                _updateFilter(const SearchFilter());
                              },
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                BreezeSpacing.lg,
                                6,
                                BreezeSpacing.lg,
                                BreezeSpacing.xl,
                              ),
                              itemCount: _hits.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final hit = _hits[index];
                                return SearchResultCard(
                                  hit: hit,
                                  mediaStorage: mediaStorage,
                                  onTap: () => _openHit(hit),
                                );
                              },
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

class _SearchPromptState extends StatelessWidget {
  const _SearchPromptState({
    required this.colors,
    required this.scheme,
    required this.reduceMotion,
  });

  final BreezeColors colors;
  final ColorScheme scheme;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: BreezeSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: ShapeDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.65),
                    shape: BreezePolygonBorder(
                      polygon: MaterialShapes.clover4Leaf,
                    ),
                  ),
                ),
                PipMascot(
                  size: 68,
                  mood: PipMood.curious,
                  reduceMotion: reduceMotion,
                ),
              ],
            ),
            const SizedBox(height: BreezeSpacing.md),
            Text(
              'Search across all days',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Type a keyword or combine Photos, Starred, Time, or Mood filters above.',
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

class _NoMatchesState extends StatelessWidget {
  const _NoMatchesState({
    required this.colors,
    required this.scheme,
    required this.reduceMotion,
    required this.onClear,
  });

  final BreezeColors colors;
  final ColorScheme scheme;
  final bool reduceMotion;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: BreezeSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: ShapeDecoration(
                    color: scheme.surfaceContainerHigh,
                    shape: BreezePolygonBorder(
                      polygon: MaterialShapes.cookie6Sided,
                    ),
                  ),
                ),
                PipMascot(
                  size: 66,
                  mood: PipMood.cloudy,
                  reduceMotion: reduceMotion,
                ),
              ],
            ),
            const SizedBox(height: BreezeSpacing.md),
            Text(
              'No matching moments',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: BreezeSpacing.sm),
            FilledButton.tonal(
              onPressed: onClear,
              child: const Text('Clear filters'),
            ),
          ],
        ),
      ),
    );
  }
}
