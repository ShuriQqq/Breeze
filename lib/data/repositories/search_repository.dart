import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/data/db/breeze_database.dart';
import 'package:breeze/data/models/hub_and_search_models.dart';
import 'package:breeze/data/models/journal_models.dart';
import 'package:breeze/data/repositories/journal_query_helper.dart';

/// Composable offline FTS5/FTS4/LIKE + metadata search repository.
class SearchRepository {
  SearchRepository({required BreezeDatabase database}) : _db = database;

  final BreezeDatabase _db;

  Stream<List<String>> watchAllTags() async* {
    yield await getAllTags();
    await for (final _ in _db.changes) {
      yield await getAllTags();
    }
  }

  Future<List<String>> getAllTags() async {
    final rows = await _db.raw.rawQuery(
      '''
      SELECT tag, COUNT(*) AS cnt
      FROM entry_tags
      GROUP BY tag
      ORDER BY cnt DESC, tag ASC
      ''',
    );
    return rows.map((r) => r['tag'] as String).toList(growable: false);
  }

  /// Searches entries matching [filter] (text query + composable filters).
  Future<List<EntrySearchHit>> search(
    SearchFilter filter, {
    int limit = 80,
    DateTime? now,
  }) async {
    final tokens = JournalQueryHelper.tokenizeQuery(filter.query);
    if (tokens.isEmpty && !filter.hasActiveFilters) {
      return const [];
    }

    final whereClauses = <String>[];
    final args = <Object?>[];

    if (filter.onlyPhotos) {
      whereClauses.add('e.has_media = 1');
    }
    if (filter.onlyStarred) {
      whereClauses.add('e.is_starred = 1');
    }
    if (filter.mood != null) {
      whereClauses.add('d.mood = ?');
      args.add(filter.mood!.storageKey);
    }
    if (filter.tag != null && filter.tag!.isNotEmpty) {
      whereClauses.add(
        'EXISTS (SELECT 1 FROM entry_tags t WHERE t.entry_id = e.id AND t.tag = ?)',
      );
      args.add(filter.tag!.toLowerCase());
    }

    _appendTimeRangeFilter(
      whereClauses,
      args,
      filter,
      now ?? DateTime.now(),
    );

    final useFts = tokens.isNotEmpty && _db.ftsMode != FtsMode.none;
    final joinFts = useFts
        ? 'JOIN entries_fts ON entries_fts.entry_id = e.id'
        : '';
    final joinDays =
        filter.mood != null ? 'JOIN journal_days d ON d.day_key = e.day_key' : '';

    final String snippetSelect;
    if (useFts && _db.ftsMode == FtsMode.fts5) {
      final ftsQuery = tokens.map((t) => '"$t"*').join(' ');
      whereClauses.insert(0, 'entries_fts MATCH ?');
      args.insert(0, ftsQuery);
      snippetSelect = "snippet(entries_fts, 2, '[', ']', '…', 14) AS hit_snippet";
    } else if (useFts && _db.ftsMode == FtsMode.fts4) {
      final ftsQuery = tokens.map((t) => '$t*').join(' ');
      whereClauses.insert(0, 'entries_fts MATCH ?');
      args.insert(0, ftsQuery);
      snippetSelect = "snippet(entries_fts, '[', ']', '…', 2, 14) AS hit_snippet";
    } else {
      for (final token in tokens) {
        whereClauses.add('LOWER(e.body) LIKE ?');
        args.add('%${token.toLowerCase()}%');
      }
      snippetSelect = 'e.body AS hit_snippet';
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final String orderBySql;
    if (filter.sortOrder == SearchSortOrder.oldest) {
      orderBySql = 'ORDER BY e.created_at ASC';
    } else if (filter.sortOrder == SearchSortOrder.relevance &&
        useFts &&
        _db.ftsMode == FtsMode.fts5) {
      orderBySql = 'ORDER BY bm25(entries_fts), e.created_at DESC';
    } else {
      orderBySql = 'ORDER BY e.created_at DESC';
    }

    args.add(limit);

    final rows = await _db.raw.rawQuery(
      '''
      SELECT
        e.id, e.day_key, e.block_id, e.body, e.word_count, e.is_starred,
        e.has_media, e.created_at, e.updated_at,
        $snippetSelect
      FROM journal_entries e
      $joinFts
      $joinDays
      $whereSql
      $orderBySql
      LIMIT ?
      ''',
      args,
    );

    final snippetsById = <String, String>{};
    for (final row in rows) {
      snippetsById[row['id'] as String] = (row['hit_snippet'] as String?) ?? '';
    }
    final entries = await JournalQueryHelper.hydrateEntries(_db.raw, rows);
    return entries
        .map(
          (e) => EntrySearchHit(
            entry: e,
            snippet: snippetsById[e.id] ?? e.body,
          ),
        )
        .toList(growable: false);
  }

  void _appendTimeRangeFilter(
    List<String> whereClauses,
    List<Object?> args,
    SearchFilter filter,
    DateTime refNow,
  ) {
    switch (filter.timeRange) {
      case SearchTimeRange.all:
        return;
      case SearchTimeRange.thisMonth:
        final ym =
            '${refNow.year.toString().padLeft(4, '0')}-${refNow.month.toString().padLeft(2, '0')}';
        whereClauses.add('e.day_key >= ? AND e.day_key <= ?');
        args.add('$ym-01');
        args.add('$ym-31');
      case SearchTimeRange.last3Months:
        final start = DateTime(refNow.year, refNow.month - 2, 1);
        whereClauses.add('e.day_key >= ?');
        args.add(DateKeyUtils.toDayKey(start));
      case SearchTimeRange.thisYear:
        final y = refNow.year.toString().padLeft(4, '0');
        whereClauses.add('e.day_key >= ? AND e.day_key <= ?');
        args.add('$y-01-01');
        args.add('$y-12-31');
      case SearchTimeRange.customMonth:
        final y = (filter.customYear ?? refNow.year).toString().padLeft(4, '0');
        final m =
            (filter.customMonth ?? refNow.month).toString().padLeft(2, '0');
        whereClauses.add('e.day_key >= ? AND e.day_key <= ?');
        args.add('$y-$m-01');
        args.add('$y-$m-31');
    }
  }
}
