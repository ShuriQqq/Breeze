import 'dart:async';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Full-text search capability detected on the active SQLite engine.
enum FtsMode { fts5, fts4, none }

/// Local SQLite + FTS5/FTS4 database wrapper for Breeze.
class BreezeDatabase {
  BreezeDatabase._(this._db, this._ftsMode);

  final Database _db;
  final FtsMode _ftsMode;
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();
  bool _closed = false;

  Database get raw => _db;
  FtsMode get ftsMode => _ftsMode;

  /// Broadcast stream emitting whenever repository mutations commit.
  Stream<void> get changes => _changesController.stream;

  void notifyChanged() {
    if (!_closed && !_changesController.isClosed) {
      _changesController.add(null);
    }
  }

  /// Opens or creates a persistent SQLite database at [filePath] with WAL mode.
  static Future<BreezeDatabase> openFile(String filePath) async {
    final factory = _platformFactory();
    var detectedMode = FtsMode.none;

    final db = await factory.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        version: 3,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          // PRAGMA journal_mode returns a row, so rawQuery is required on Android.
          await db.rawQuery('PRAGMA journal_mode = WAL');
          await db.execute('PRAGMA synchronous = NORMAL');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
          detectedMode = await _initFts(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await _upgradeSchema(db, oldVersion);
        },
        onOpen: (db) async {
          await _ensureExtraIndexes(db);
          detectedMode = await _detectOrInitFts(db);
        },
      ),
    );

    return BreezeDatabase._(db, detectedMode);
  }

  /// Creates an isolated in-memory SQLite database (for automated tests).
  static Future<BreezeDatabase> openInMemory() async {
    sqfliteFfiInit();
    var detectedMode = FtsMode.none;

    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 3,
        singleInstance: false,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
          detectedMode = await _initFts(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await _upgradeSchema(db, oldVersion);
        },
      ),
    );

    return BreezeDatabase._(db, detectedMode);
  }

  /// Executes [action] inside a SQLite transaction.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return _db.transaction(action);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _changesController.close();
    await _db.close();
  }

  static DatabaseFactory _platformFactory() {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      return databaseFactoryFfi;
    }
    return databaseFactory;
  }

  static Future<void> _upgradeSchema(Database db, int oldVersion) async {
    if (oldVersion < 2) {
      final columns = await db.rawQuery('PRAGMA table_info(journal_days)');
      final hasBanner = columns.any((c) => c['name'] == 'banner_path');
      if (!hasBanner) {
        await db.execute(
          'ALTER TABLE journal_days ADD COLUMN banner_path TEXT NULL',
        );
      }
    }
    if (oldVersion < 3) {
      final entryColumns = await db.rawQuery('PRAGMA table_info(journal_entries)');
      final hasBlockId = entryColumns.any((c) => c['name'] == 'block_id');
      if (!hasBlockId) {
        await db.execute(
          "ALTER TABLE journal_entries ADD COLUMN block_id TEXT NOT NULL DEFAULT ''",
        );
      }

      // Backfill legacy rows into 10-minute moment blocks per day.
      final rows = await db.rawQuery(
        "SELECT id, day_key, created_at FROM journal_entries WHERE block_id = '' ORDER BY day_key ASC, created_at ASC, id ASC",
      );
      String? currentDay;
      String? currentBlockId;
      int? lastCreatedAt;
      const tenMinutesMs = 10 * 60 * 1000;

      for (final row in rows) {
        final id = row['id'] as String;
        final dayKey = row['day_key'] as String;
        final createdAt = row['created_at'] as int;
        final sameCluster = currentDay == dayKey &&
            lastCreatedAt != null &&
            (createdAt - lastCreatedAt).abs() <= tenMinutesMs;
        if (!sameCluster) {
          currentDay = dayKey;
          currentBlockId = id;
        }
        lastCreatedAt = createdAt;
        await db.rawUpdate(
          'UPDATE journal_entries SET block_id = ? WHERE id = ?',
          [currentBlockId, id],
        );
      }

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_entries_block
          ON journal_entries(day_key, block_id, created_at)
      ''');
    }
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_days (
        day_key       TEXT PRIMARY KEY,
        mood          TEXT NULL,
        banner_path   TEXT NULL,
        is_completed  INTEGER NOT NULL DEFAULT 0,
        completed_at  INTEGER NULL,
        entry_count   INTEGER NOT NULL DEFAULT 0,
        word_count    INTEGER NOT NULL DEFAULT 0,
        updated_at    INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_entries (
        id            TEXT PRIMARY KEY,
        day_key       TEXT NOT NULL REFERENCES journal_days(day_key) ON DELETE CASCADE,
        block_id      TEXT NOT NULL DEFAULT '',
        body          TEXT NOT NULL,
        word_count    INTEGER NOT NULL DEFAULT 0,
        is_starred    INTEGER NOT NULL DEFAULT 0,
        has_media     INTEGER NOT NULL DEFAULT 0,
        created_at    INTEGER NOT NULL,
        updated_at    INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS entry_media (
        id            TEXT PRIMARY KEY,
        entry_id      TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
        day_key       TEXT NOT NULL REFERENCES journal_days(day_key) ON DELETE CASCADE,
        relative_path TEXT NOT NULL,
        width         INTEGER NULL,
        height        INTEGER NULL,
        size_bytes    INTEGER NOT NULL,
        sort_order    INTEGER NOT NULL DEFAULT 0,
        created_at    INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS entry_tags (
        entry_id      TEXT NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
        tag           TEXT NOT NULL,
        PRIMARY KEY (entry_id, tag)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_entries_day_created
        ON journal_entries(day_key, created_at)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_entries_block
        ON journal_entries(day_key, block_id, created_at)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_entries_created
        ON journal_entries(created_at DESC)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_entries_starred
        ON journal_entries(is_starred, created_at DESC)
        WHERE is_starred = 1
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_media_entry
        ON entry_media(entry_id, sort_order)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_media_day
        ON entry_media(day_key)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_tags_tag
        ON entry_tags(tag, entry_id)
    ''');
    await _ensureExtraIndexes(db);
  }

  static Future<void> _ensureExtraIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_media_relative_path
        ON entry_media(relative_path)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_days_banner_path
        ON journal_days(banner_path)
        WHERE banner_path IS NOT NULL
    ''');
  }

  static Future<FtsMode> _initFts(Database db) async {
    try {
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS entries_fts USING fts5(
          entry_id UNINDEXED,
          day_key UNINDEXED,
          body,
          tokenize = 'porter unicode61'
        )
      ''');
      return FtsMode.fts5;
    } catch (_) {
      try {
        await db.execute('''
          CREATE VIRTUAL TABLE IF NOT EXISTS entries_fts USING fts4(
            entry_id,
            day_key,
            body,
            tokenize=porter
          )
        ''');
        return FtsMode.fts4;
      } catch (_) {
        return FtsMode.none;
      }
    }
  }

  static Future<FtsMode> _detectOrInitFts(Database db) async {
    final rows = await db.rawQuery(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'entries_fts'",
    );
    if (rows.isEmpty) {
      return _initFts(db);
    }
    final sql = (rows.first['sql'] as String? ?? '').toLowerCase();
    if (sql.contains('fts5')) return FtsMode.fts5;
    if (sql.contains('fts4')) return FtsMode.fts4;
    return FtsMode.none;
  }
}
