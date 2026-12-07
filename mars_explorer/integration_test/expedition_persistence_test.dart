import 'package:explorador_marte/data/database/app_database.dart';
import 'package:explorador_marte/data/datasources/expedition_sqlite_datasource.dart';
import 'package:explorador_marte/data/models/expedition_model.dart';
import 'package:explorador_marte/data/repositories/expedition_repository_impl.dart';
import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/planning_region.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Wraps the real data source and corrupts the second point of every update
/// so the SQLite CHECK on latitude fails mid-transaction.
class CorruptingDataSource extends ExpeditionSqliteDataSource {
  CorruptingDataSource(super.appDatabase);

  @override
  Future<ExpeditionRecord?> update(ExpeditionRecord record) {
    final points = [...record.points];
    final second = points[1];
    points[1] = ExpeditionPointRecord(
      id: second.id,
      latitude: 95,
      longitude: second.longitude,
    );
    return super.update(
      ExpeditionRecord(
        id: record.id,
        name: record.name,
        regionId: record.regionId,
        createdAtUtcMs: record.createdAtUtcMs,
        updatedAtUtcMs: record.updatedAtUtcMs,
        points: points,
      ),
    );
  }
}

GeoCoordinate at(double lat, double lon) =>
    GeoCoordinate(latitude: lat, longitude: lon);

ExpeditionDraft newDraft(
  String name, {
  RoverId rover = RoverId.perseverance,
  List<ExpeditionPoint>? points,
  int? id,
}) => ExpeditionDraft(
  id: id,
  name: name,
  rover: rover,
  points:
      points ??
      [
        ExpeditionPoint(coordinate: at(18.44, 77.45), label: 'Inicio'),
        ExpeditionPoint(coordinate: at(18.45, 77.46), sourceWaypointId: 'p_1'),
        ExpeditionPoint(coordinate: at(18.47, 77.44)),
      ],
);

final DateTime t0 = DateTime.utc(2026, 12, 6, 10, 0, 0, 123);
final DateTime t1 = DateTime.utc(2026, 12, 6, 11, 30, 0, 456);

// Synthetic local extents for SQLite tests. Actual NASA bounds are tested
// separately in planning_region_snapshot_test.dart.
Future<PlanningRegion> testRegion(RoverId rover) async => PlanningRegion(
  rover: rover,
  bounds: switch (rover) {
    RoverId.perseverance => GeoBounds(
      south: 18.4,
      north: 18.5,
      west: 77.4,
      east: 77.5,
    ),
    RoverId.curiosity => GeoBounds(
      south: -4.6,
      north: -4.5,
      west: 137.4,
      east: 137.5,
    ),
  },
);

void expectSamePoints(List<ExpeditionPoint> actual, List<ExpeditionPoint> exp) {
  expect(actual.length, exp.length);
  for (var i = 0; i < exp.length; i++) {
    expect(actual[i].coordinate.latitude, exp[i].coordinate.latitude);
    expect(actual[i].coordinate.longitude, exp[i].coordinate.longitude);
    expect(actual[i].label, exp[i].label);
    expect(actual[i].sourceWaypointId, exp[i].sourceWaypointId);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  var counter = 0;
  late String dbPath;
  late AppDatabase appDb;
  late ExpeditionSqliteDataSource source;
  late ExpeditionRepositoryImpl repo;
  final extraDbs = <AppDatabase>[];

  AppDatabase openDb() =>
      AppDatabase(factory: databaseFactory, resolvePath: () async => dbPath);

  void wire() {
    appDb = openDb();
    source = ExpeditionSqliteDataSource(appDb);
    repo = ExpeditionRepositoryImpl(source, loadPlanningRegion: testRegion);
  }

  setUp(() async {
    dbPath = p.join(
      await getDatabasesPath(),
      'qa_m06_${DateTime.now().microsecondsSinceEpoch}_${counter++}.db',
    );
    wire();
  });

  tearDown(() async {
    await appDb.close();
    for (final db in extraDbs) {
      await db.close();
    }
    extraDbs.clear();
    await databaseFactory.deleteDatabase(dbPath);
  });

  Future<int> count(String table, [String? where, List<Object?>? args]) async {
    final db = await appDb.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table${where == null ? '' : ' WHERE $where'}',
      args,
    );
    return rows.single['c']! as int;
  }

  Future<List<Map<String, Object?>>> pointRows(int id) async {
    final db = await appDb.database;
    return db.query(
      'expedition_points',
      where: 'expedition_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
  }

  testWidgets('AC07 invalid direct writes leave SQLite unchanged', (
    tester,
  ) async {
    final original = await repo.create(newDraft('Intacta'), nowUtc: t0);
    final before = await pointRows(original.id);
    final invalid = isA<ExpeditionFailure>().having(
      (f) => f.kind,
      'kind',
      ExpeditionFailureKind.validation,
    );
    await expectLater(
      repo.create(newDraft('   '), nowUtc: t1),
      throwsA(invalid),
    );
    await expectLater(
      repo.update(
        newDraft(
          'No guardada',
          id: original.id,
          points: [original.points.first],
        ),
        nowUtc: t1,
      ),
      throwsA(invalid),
    );
    final saved = (await repo.list()).single;
    expect(saved.id, original.id);
    expect(saved.name, original.name);
    expect(saved.updatedAtUtc, original.updatedAtUtc);
    expect(await pointRows(original.id), before);
    expect(await count('expedition_points'), before.length);
  });

  testWidgets('AC08 create, list once, close and reopen the same file', (
    tester,
  ) async {
    final draft = newDraft('Ruta persistente');
    final created = await repo.create(draft, nowUtc: t0);
    expect(created.createdAtUtc, t0);
    expect(created.updatedAtUtc, t0);

    var list = await repo.list();
    expect(list.where((e) => e.id == created.id), hasLength(1));
    expect(list, hasLength(1));

    void verify(Expedition e) {
      expect(e.id, created.id);
      expect(e.name, 'Ruta persistente');
      expect(e.rover, RoverId.perseverance);
      expectSamePoints(e.points, draft.points);
      expect(e.createdAtUtc, t0);
      expect(e.updatedAtUtc, t0);
      expect(e.createdAtUtc.isUtc, isTrue);
      expect(e.updatedAtUtc.isUtc, isTrue);
      expect(e.points.every((pt) => pt.id != null), isTrue);
    }

    verify(list.single);
    final pointIds = created.points.map((e) => e.id).toList();

    await appDb.close();
    wire();
    final fk = await (await appDb.database).rawQuery('PRAGMA foreign_keys');
    expect(fk.single.values.single, 1);

    list = await repo.list();
    expect(list, hasLength(1));
    verify(list.single);
    verify(await repo.findById(created.id));
    expect(list.single.points.map((e) => e.id).toList(), pointIds);
  });

  testWidgets('AC09 update keeps identity and persists rename and order', (
    tester,
  ) async {
    final created = await repo.create(newDraft('Original'), nowUtc: t0);
    final other = await repo.create(newDraft('Otra'), nowUtc: t0);
    final oldIds = created.points.map((e) => e.id!).toList();

    final reordered = [
      created.points[2],
      created.points[0],
      ExpeditionPoint(coordinate: at(18.50, 77.40), label: 'Nuevo'),
    ];
    final updated = await repo.update(
      ExpeditionDraft(
        id: created.id,
        name: 'Renombrada',
        rover: created.rover,
        points: reordered,
      ),
      nowUtc: t1,
    );
    expect(updated.id, created.id);
    expect(updated.createdAtUtc, t0);
    expect(updated.updatedAtUtc, t1);
    expect(updated.name, 'Renombrada');

    final stored = await repo.findById(created.id);
    expect(stored.points.map((e) => e.coordinate.latitude), [
      18.47,
      18.44,
      18.50,
    ]);
    expect(stored.points[0].id, oldIds[2]);
    expect(stored.points[1].id, oldIds[0]);
    expect(oldIds.contains(stored.points[2].id), isFalse);
    expect(stored.points[2].label, 'Nuevo');
    expect(stored.createdAtUtc, t0);
    expect(stored.updatedAtUtc, t1);

    final list = await repo.list();
    expect(list, hasLength(2));
    expect(list.where((e) => e.id == created.id), hasLength(1));
    expect(await count('expeditions', 'id = ?', [created.id]), 1);
    expect((await pointRows(created.id)).map((r) => r['position']), [0, 1, 2]);
    // Most recently updated first.
    expect(list.first.id, created.id);
    expect(list.last.id, other.id);
  });

  testWidgets('AC09 clock before creation still advances modification', (
    tester,
  ) async {
    final created = await repo.create(newDraft('Reloj'), nowUtc: t1);
    final updated = await repo.update(
      created.toDraft(),
      nowUtc: t0, // earlier than createdAt
    );
    expect(updated.updatedAtUtc.isAfter(created.updatedAtUtc), isTrue);
    expect(
      (await repo.findById(created.id)).updatedAtUtc,
      updated.updatedAtUtc,
    );
  });

  testWidgets('AC09 same millisecond and regressed clock persist in order', (
    tester,
  ) async {
    final original = await repo.create(newDraft('Original'), nowUtc: t0);
    final other = await repo.create(newDraft('Otra'), nowUtc: t1);
    final first = await repo.update(original.toDraft(), nowUtc: t1);
    final sameTick = await repo.update(first.toDraft(), nowUtc: t1);
    final reordered = sameTick.points.reversed.toList(growable: false);
    final last = await repo.update(
      ExpeditionDraft(
        id: sameTick.id,
        name: 'Editada',
        rover: sameTick.rover,
        points: reordered,
      ),
      nowUtc: t0.add(const Duration(minutes: 15)),
    );

    expect(first.updatedAtUtc, t1);
    expect(sameTick.updatedAtUtc.isAfter(first.updatedAtUtc), isTrue);
    expect(last.updatedAtUtc.isAfter(sameTick.updatedAtUtc), isTrue);

    await appDb.close();
    wire();
    final saved = await repo.findById(original.id);
    expect(saved.id, original.id);
    expect(saved.createdAtUtc, t0);
    expect(saved.createdAtUtc.isUtc, isTrue);
    expect(saved.updatedAtUtc, last.updatedAtUtc);
    expect(saved.updatedAtUtc.isUtc, isTrue);
    expect(saved.name, 'Editada');
    expect(saved.points.map((p) => p.id), reordered.map((p) => p.id));
    expectSamePoints(saved.points, reordered);
    expect((await repo.list()).map((e) => e.id), [original.id, other.id]);
  });

  testWidgets('AC09 update of a missing id is notFound', (tester) async {
    await expectLater(
      repo.update(newDraft('Fantasma', id: 999), nowUtc: t1),
      throwsA(
        isA<ExpeditionFailure>().having(
          (f) => f.kind,
          'kind',
          ExpeditionFailureKind.notFound,
        ),
      ),
    );
    expect(await count('expeditions'), 0);
  });

  testWidgets('AC09 changing rover is rejected and leaves data unchanged', (
    tester,
  ) async {
    final created = await repo.create(newDraft('Region'), nowUtc: t0);
    await expectLater(
      repo.update(
        ExpeditionDraft(
          id: created.id,
          name: 'Cambiada',
          rover: RoverId.curiosity,
          points: [
            ExpeditionPoint(coordinate: at(-4.59, 137.44)),
            ExpeditionPoint(coordinate: at(-4.58, 137.45)),
          ],
        ),
        nowUtc: t1,
      ),
      throwsA(
        isA<ExpeditionFailure>()
            .having((f) => f.kind, 'kind', ExpeditionFailureKind.validation)
            .having(
              (f) => f.issues,
              'issues',
              contains(
                const ExpeditionIssue(ExpeditionIssueKind.regionMismatch),
              ),
            ),
      ),
    );
    final stored = await repo.findById(created.id);
    expect(stored.name, 'Region');
    expect(stored.rover, RoverId.perseverance);
    expect(stored.updatedAtUtc, t0);
    expect(stored.points.map((e) => e.id), created.points.map((e) => e.id));
  });

  testWidgets('AC10 delete removes expedition and points by cascade', (
    tester,
  ) async {
    final a = await repo.create(newDraft('A'), nowUtc: t0);
    final b = await repo.create(newDraft('B'), nowUtc: t0);
    expect(await count('expedition_points', 'expedition_id = ?', [a.id]), 3);

    await repo.delete(a.id);
    expect(await count('expeditions', 'id = ?', [a.id]), 0);
    expect(await count('expedition_points', 'expedition_id = ?', [a.id]), 0);
    await expectLater(
      repo.findById(a.id),
      throwsA(
        isA<ExpeditionFailure>().having(
          (f) => f.kind,
          'kind',
          ExpeditionFailureKind.notFound,
        ),
      ),
    );
    await expectLater(
      repo.delete(a.id),
      throwsA(
        isA<ExpeditionFailure>().having(
          (f) => f.kind,
          'kind',
          ExpeditionFailureKind.notFound,
        ),
      ),
    );

    final remaining = await repo.list();
    expect(remaining.map((e) => e.id), [b.id]);
    expect(remaining.single.points, hasLength(3));
    expect(await count('expedition_points', 'expedition_id = ?', [b.id]), 3);
  });

  testWidgets('AC10 failing update rolls back header and points', (
    tester,
  ) async {
    final created = await repo.create(newDraft('Intacta'), nowUtc: t0);
    final before = await pointRows(created.id);
    final oldIds = created.points.map((e) => e.id).toList();

    final bad = ExpeditionRecord(
      id: created.id,
      name: 'Nunca guardada',
      regionId: 'perseverance',
      createdAtUtcMs: t0.millisecondsSinceEpoch,
      updatedAtUtcMs: t1.millisecondsSinceEpoch,
      points: [
        ExpeditionPointRecord(id: oldIds[0], latitude: 18.1, longitude: 77.1),
        ExpeditionPointRecord(id: oldIds[1], latitude: 95, longitude: 77.2),
        ExpeditionPointRecord(id: oldIds[2], latitude: 18.3, longitude: 77.3),
      ],
    );
    await expectLater(source.update(bad), throwsA(isA<DatabaseException>()));

    final stored = await repo.findById(created.id);
    expect(stored.name, 'Intacta');
    expect(stored.updatedAtUtc, t0);
    expect(stored.points.map((e) => e.id), oldIds);
    expect(stored.points.map((e) => e.coordinate.latitude), [
      18.44,
      18.45,
      18.47,
    ]);
    expect(await pointRows(created.id), before);
    expect(
      await count('expedition_points', 'expedition_id = ?', [created.id]),
      3,
    );
  });

  testWidgets('AC10 the same failure via the repository is storage', (
    tester,
  ) async {
    final failing = ExpeditionRepositoryImpl(
      CorruptingDataSource(appDb),
      loadPlanningRegion: testRegion,
    );
    final created = await failing.create(newDraft('Repo'), nowUtc: t0);
    await expectLater(
      failing.update(
        ExpeditionDraft(
          id: created.id,
          name: 'Cambio',
          rover: created.rover,
          points: created.points.reversed.toList(),
        ),
        nowUtc: t1,
      ),
      throwsA(
        isA<ExpeditionFailure>().having(
          (f) => f.kind,
          'kind',
          ExpeditionFailureKind.storage,
        ),
      ),
    );
    final stored = await repo.findById(created.id);
    expect(stored.name, 'Repo');
    expect(stored.updatedAtUtc, t0);
    expect(stored.points.map((e) => e.id), created.points.map((e) => e.id));
    expect(stored.points.map((e) => e.coordinate.latitude), [
      18.44,
      18.45,
      18.47,
    ]);
  });

  testWidgets('foreign keys are enforced for orphan points', (tester) async {
    final db = await appDb.database;
    await expectLater(
      db.insert('expedition_points', {
        'expedition_id': 12345,
        'position': 0,
        'latitude': 18.4,
        'longitude': 77.4,
      }),
      throwsA(isA<DatabaseException>()),
    );
    expect(await count('expedition_points'), 0);
  });

  testWidgets('SQL metacharacters in a name round-trip verbatim', (
    tester,
  ) async {
    const name = "Robert'); DROP TABLE expeditions;--";
    expect(name.length, lessThanOrEqualTo(80));
    final created = await repo.create(newDraft(name), nowUtc: t0);
    final stored = await repo.findById(created.id);
    expect(stored.name, name);
    expect((await repo.list()).single.name, name);
    final db = await appDb.database;
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      ['expeditions'],
    );
    expect(tables, hasLength(1));
    // Also through update.
    const name2 = "x'; DELETE FROM expedition_points;--";
    await repo.update(
      ExpeditionDraft(
        id: created.id,
        name: name2,
        rover: created.rover,
        points: created.points,
      ),
      nowUtc: t1,
    );
    expect((await repo.findById(created.id)).name, name2);
    expect(await count('expedition_points'), 3);
  });

  testWidgets('AUTOINCREMENT never reuses the id of a deleted expedition', (
    tester,
  ) async {
    final a = await repo.create(newDraft('A'), nowUtc: t0);
    final b = await repo.create(newDraft('B'), nowUtc: t0);
    expect(b.id, greaterThan(a.id));
    await repo.delete(b.id);
    final c = await repo.create(newDraft('C'), nowUtc: t0);
    expect(c.id, greaterThan(b.id));
    // Same for points.
    final maxPoint = (await pointRows(c.id)).first['id']! as int;
    expect(maxPoint, greaterThan(b.points.last.id!));
  });

  testWidgets('AppDatabase shares one instance across concurrent calls', (
    tester,
  ) async {
    final results = await Future.wait([appDb.database, appDb.database]);
    expect(identical(results[0], results[1]), isTrue);
    expect(identical(await appDb.database, results[0]), isTrue);
  });

  testWidgets('AppDatabase recovers after a failed open', (tester) async {
    var calls = 0;
    final flaky = AppDatabase(
      factory: databaseFactory,
      resolvePath: () async {
        calls++;
        if (calls == 1) throw StateError('path unavailable');
        return dbPath;
      },
    );
    extraDbs.add(flaky);
    await expectLater(flaky.database, throwsA(isA<StateError>()));
    final db = await flaky.database;
    expect(db.isOpen, isTrue);
    expect(calls, 2);
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE name = 'expeditions'",
    );
    expect(tables, hasLength(1));
  });
}
