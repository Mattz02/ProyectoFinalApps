import 'package:explorador_marte/data/database/app_database.dart';
import 'package:explorador_marte/data/datasources/expedition_sqlite_datasource.dart';
import 'package:explorador_marte/data/models/expedition_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

// Host fallback for AC09. Run the actual data source through a transaction
// double; the device suite separately exercises persistence and reopening.
class _Transaction extends Fake implements Transaction {
  final header = <String, Object?>{
    'id': 1,
    'name': 'Original',
    'region_id': 'perseverance',
    'created_at_utc': 1000,
    'updated_at_utc': 1000,
  };

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async => table == 'expeditions'
      ? [
          if (columns == null)
            Map.of(header)
          else
            {for (final name in columns) name: header[name]},
        ]
      : [];

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async => 0;

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    expect(table, 'expeditions');
    expect(whereArgs, [1]);
    header.addAll(values);
    return 1;
  }
}

class _Database extends Fake implements Database {
  final txn = _Transaction();

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action, {
    bool? exclusive,
  }) => action(txn);
}

class _AppDatabase extends Fake implements AppDatabase {
  final db = _Database();

  @override
  Future<Database> get database async => db;
}

void main() {
  test(
    'AC09 update advances on the same millisecond and clock regression',
    () async {
      final source = ExpeditionSqliteDataSource(_AppDatabase());
      Future<ExpeditionRecord> updateAt(int clockMs) async =>
          (await source.update(
            ExpeditionRecord(
              id: 1,
              name: 'Editada',
              regionId: 'perseverance',
              createdAtUtcMs: clockMs,
              updatedAtUtcMs: clockMs,
              points: const [],
            ),
          ))!;

      final first = await updateAt(2000);
      final sameTick = await updateAt(2000);
      final last = await updateAt(1500);
      expect(first.updatedAtUtcMs, 2000);
      expect(sameTick.updatedAtUtcMs, greaterThan(first.updatedAtUtcMs));
      expect(last.updatedAtUtcMs, greaterThan(sameTick.updatedAtUtcMs));
      expect(last.createdAtUtcMs, 1000);
    },
  );
}
