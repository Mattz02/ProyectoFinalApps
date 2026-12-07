import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/expedition_model.dart';

/// Thrown when an update would move a stored expedition to another region.
final class RegionChangeRejected implements Exception {
  const RegionChangeRejected();
}

/// Parameterized SQL access to expedition tables. Every write runs in a
/// single transaction that uses only its transaction handle, so a failure at
/// any statement rolls back the whole operation.
class ExpeditionSqliteDataSource {
  ExpeditionSqliteDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const _expeditions = 'expeditions';
  static const _points = 'expedition_points';

  Future<List<ExpeditionRecord>> fetchAll() async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final headers = await txn.query(
        _expeditions,
        orderBy: 'updated_at_utc DESC, id DESC',
      );
      final pointRows = await txn.query(
        _points,
        orderBy: 'expedition_id ASC, position ASC',
      );
      final byExpedition = <int, List<ExpeditionPointRecord>>{};
      for (final row in pointRows) {
        byExpedition
            .putIfAbsent(row['expedition_id']! as int, () => [])
            .add(ExpeditionPointRecord.fromRow(row));
      }
      return [
        for (final header in headers)
          ExpeditionRecord.fromRow(
            header,
            byExpedition[header['id']! as int] ?? const [],
          ),
      ];
    });
  }

  Future<ExpeditionRecord?> fetchById(int id) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) => _read(txn, id));
  }

  /// Inserts header and ordered points; incoming point ids are ignored.
  Future<ExpeditionRecord> insert(ExpeditionRecord record) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final id = await txn.insert(_expeditions, record.headerRow());
      for (var i = 0; i < record.points.length; i++) {
        await txn.insert(
          _points,
          record.points[i].row(expeditionId: id, position: i),
        );
      }
      return (await _read(txn, id))!;
    });
  }

  /// Replaces name, update time and ordered points of `record.id`,
  /// preserving its creation time. Point ids are kept only when they already
  /// belong to this expedition and are not repeated; others get new ids.
  /// Returns `null` if the expedition does not exist.
  Future<ExpeditionRecord?> update(ExpeditionRecord record) async {
    final id = record.id;
    if (id == null) throw ArgumentError('Update requires an id.');
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        _expeditions,
        columns: ['region_id', 'updated_at_utc'],
        where: 'id = ?',
        whereArgs: [id],
      );
      if (existing.isEmpty) return null;
      if (existing.single['region_id'] != record.regionId) {
        throw const RegionChangeRejected();
      }
      final previousUpdate = existing.single['updated_at_utc']! as int;
      // SQLite stores milliseconds. Advance on every committed edit, even
      // if the clock repeats a tick or moves backwards.
      final updatedAt = math.max(record.updatedAtUtcMs, previousUpdate + 1);
      // Never commit a value that cannot be decoded into a Dart DateTime.
      if (updatedAt > 8640000000000000) {
        throw StateError('Expedition update time is out of range.');
      }

      final ownedIds = {
        for (final row in await txn.query(
          _points,
          columns: ['id'],
          where: 'expedition_id = ?',
          whereArgs: [id],
        ))
          row['id']! as int,
      };
      await txn.delete(_points, where: 'expedition_id = ?', whereArgs: [id]);
      await txn.update(
        _expeditions,
        {
          'name': record.name,
          'updated_at_utc': updatedAt,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      final retained = <int>{};
      for (var i = 0; i < record.points.length; i++) {
        final point = record.points[i];
        final keepId =
            point.id != null &&
            ownedIds.contains(point.id) &&
            retained.add(point.id!);
        await txn.insert(
          _points,
          point.row(expeditionId: id, position: i, includeId: keepId),
        );
      }
      return _read(txn, id);
    });
  }

  /// Deletes the expedition; points go by `ON DELETE CASCADE`.
  /// Returns whether a row existed.
  Future<bool> delete(int id) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final count = await txn.delete(
        _expeditions,
        where: 'id = ?',
        whereArgs: [id],
      );
      return count > 0;
    });
  }

  Future<ExpeditionRecord?> _read(DatabaseExecutor executor, int id) async {
    final headers = await executor.query(
      _expeditions,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (headers.isEmpty) return null;
    final points = await executor.query(
      _points,
      where: 'expedition_id = ?',
      whereArgs: [id],
      orderBy: 'position ASC',
    );
    return ExpeditionRecord.fromRow(headers.single, [
      for (final row in points) ExpeditionPointRecord.fromRow(row),
    ]);
  }
}
