import 'package:sqflite/sqflite.dart';

/// Application-scoped SQLite connection (Week 6 Singleton intent): create
/// one instance in the composition root and inject it. Concurrent first
/// requests share a single opening [Future]; a failed open is forgotten so a
/// later request can retry. Tests inject their own factory/path and may
/// [close] and reopen the same file.
class AppDatabase {
  AppDatabase({required this._factory, required this._resolvePath});

  static const int schemaVersion = 1;

  final DatabaseFactory _factory;
  final Future<String> Function() _resolvePath;
  Future<Database>? _opening;

  /// The open connection, opening it on first use.
  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    try {
      final path = await _resolvePath();
      return await _factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: _configure,
          onCreate: _create,
          onUpgrade: _upgrade,
        ),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  /// Closes the connection if open. The next [database] access reopens it.
  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening == null) return;
    try {
      await (await opening).close();
    } catch (_) {
      // A connection that never opened has nothing to close.
    }
  }

  static Future<void> _configure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _create(Database db, int version) async {
    final batch = db.batch();
    for (final statement in schemaV1) {
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _upgrade(Database db, int from, int to) async {
    // Version 1 is the first schema. Future versions add ordered, tested
    // migration steps here; never drop user data implicitly.
    throw StateError('No migration from schema $from to $to.');
  }

  /// Schema v1. CHECK constraints mirror the domain rules as a second line
  /// of defense; distances are derived from coordinates and not stored.
  /// AUTOINCREMENT prevents reuse of IDs after deletions, so a stale editor
  /// or list can never address a different expedition or point.
  static const List<String> schemaV1 = [
    '''
CREATE TABLE expeditions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL
    CHECK (length(name) BETWEEN 1 AND 80 AND name = trim(name)),
  region_id TEXT NOT NULL CHECK (region_id IN ('perseverance', 'curiosity')),
  created_at_utc INTEGER NOT NULL,
  updated_at_utc INTEGER NOT NULL,
  CHECK (updated_at_utc >= created_at_utc)
)''',
    '''
CREATE TABLE expedition_points (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  expedition_id INTEGER NOT NULL
    REFERENCES expeditions(id) ON DELETE CASCADE,
  position INTEGER NOT NULL CHECK (position >= 0 AND position < 200),
  latitude REAL NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude REAL NOT NULL CHECK (longitude >= -180 AND longitude < 180),
  label TEXT CHECK (label IS NULL OR length(label) BETWEEN 1 AND 80),
  source_waypoint_id TEXT
    CHECK (source_waypoint_id IS NULL OR length(source_waypoint_id) BETWEEN 1 AND 64),
  UNIQUE (expedition_id, position)
)''',
  ];
}
