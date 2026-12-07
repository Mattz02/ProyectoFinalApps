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
import 'package:sqflite/sqflite.dart';

/// Factory that must never be used: the fake data source never opens a DB.
final class _NeverFactory implements DatabaseFactory {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Database must not be opened in host tests.');
}

/// Stand-in for a sqflite DatabaseException (abstract in the package).
final class _FakeDatabaseException implements DatabaseException {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  @override
  String toString() => 'FakeDatabaseException';
}

class FakeDataSource extends ExpeditionSqliteDataSource {
  FakeDataSource()
    : super(
        AppDatabase(
          factory: _NeverFactory(),
          resolvePath: () async => 'unused',
        ),
      );

  Future<List<ExpeditionRecord>> Function()? onFetchAll;
  Future<ExpeditionRecord?> Function(int id)? onFetchById;
  Future<ExpeditionRecord> Function(ExpeditionRecord)? onInsert;
  Future<ExpeditionRecord?> Function(ExpeditionRecord)? onUpdate;
  Future<bool> Function(int id)? onDelete;

  @override
  Future<List<ExpeditionRecord>> fetchAll() => onFetchAll!();

  @override
  Future<ExpeditionRecord?> fetchById(int id) => onFetchById!(id);

  @override
  Future<ExpeditionRecord> insert(ExpeditionRecord record) => onInsert!(record);

  @override
  Future<ExpeditionRecord?> update(ExpeditionRecord record) =>
      onUpdate!(record);

  @override
  Future<bool> delete(int id) => onDelete!(id);
}

ExpeditionRecord record({
  int? id = 1,
  String regionId = 'perseverance',
  double lat = 18.44,
}) => ExpeditionRecord(
  id: id,
  name: 'Ruta',
  regionId: regionId,
  createdAtUtcMs: 1000,
  updatedAtUtcMs: 2000,
  points: [
    ExpeditionPointRecord(id: 1, latitude: lat, longitude: 77.45),
    const ExpeditionPointRecord(id: 2, latitude: 18.45, longitude: 77.45),
  ],
);

ExpeditionDraft draft({int? id}) => ExpeditionDraft(
  id: id,
  name: 'Ruta',
  rover: RoverId.perseverance,
  points: [
    ExpeditionPoint(
      coordinate: GeoCoordinate(latitude: 18.44, longitude: 77.45),
    ),
    ExpeditionPoint(
      coordinate: GeoCoordinate(latitude: 18.45, longitude: 77.45),
    ),
  ],
);

final DateTime now = DateTime.utc(2026, 12, 6, 12);

Matcher failure(ExpeditionFailureKind kind) =>
    isA<ExpeditionFailure>().having((f) => f.kind, 'kind', kind);

void main() {
  late FakeDataSource source;
  late ExpeditionRepositoryImpl repo;
  Future<PlanningRegion> regionFor(RoverId rover) async => PlanningRegion(
    rover: rover,
    bounds: GeoBounds(south: 18.4, north: 18.5, west: 77.4, east: 77.5),
  );

  setUp(() {
    source = FakeDataSource();
    repo = ExpeditionRepositoryImpl(source, loadPlanningRegion: regionFor);
  });

  group('AC07 repository write boundary', () {
    final points = draft().points;
    final cases = [
      ('blank name', '   ', points, ExpeditionIssueKind.nameEmpty),
      ('long name', '🚀' * 81, points, ExpeditionIssueKind.nameTooLong),
      (
        'one point',
        'Ruta',
        points.take(1).toList(),
        ExpeditionIssueKind.tooFewPoints,
      ),
      (
        '201 points',
        'Ruta',
        List.filled(201, points.first),
        ExpeditionIssueKind.tooManyPoints,
      ),
      (
        'outside region',
        'Ruta',
        [
          points.first,
          ExpeditionPoint(coordinate: GeoCoordinate(latitude: 0, longitude: 0)),
        ],
        ExpeditionIssueKind.pointOutsideRegion,
      ),
      (
        'control in source ID',
        'Ruta',
        [
          points.first,
          ExpeditionPoint(
            coordinate: points.last.coordinate,
            sourceWaypointId: '\x00P',
          ),
        ],
        ExpeditionIssueKind.pointSourceInvalid,
      ),
    ];
    for (final (label, name, route, issue) in cases) {
      test('$label is rejected before create and update writes', () async {
        var writes = 0;
        source.onInsert = (_) async {
          writes++;
          return record();
        };
        source.onUpdate = (_) async {
          writes++;
          return record();
        };
        ExpeditionDraft input(int? id) => ExpeditionDraft(
          id: id,
          name: name,
          rover: RoverId.perseverance,
          points: route,
        );
        final rejected = isA<ExpeditionFailure>()
            .having((f) => f.kind, 'kind', ExpeditionFailureKind.validation)
            .having(
              (f) => f.issues.map((i) => i.kind),
              'issues',
              contains(issue),
            );
        await expectLater(
          repo.create(input(null), nowUtc: now),
          throwsA(rejected),
        );
        await expectLater(
          repo.update(input(1), nowUtc: now),
          throwsA(rejected),
        );
        expect(writes, 0);
      });
    }
    for (final size in [2, 200]) {
      test('accepts $size ordered points and normalizes valid text', () async {
        final route = List.generate(
          size,
          (i) => ExpeditionPoint(
            coordinate: GeoCoordinate(
              latitude: 18.4 + i / 10000,
              longitude: 77.45,
            ),
            label: ' Punto $i ',
          ),
        );
        final name = '🚀' * 80;
        var writes = 0;
        source.onInsert = (r) async {
          writes++;
          expect(r.name, name);
          expect(
            r.points.map((p) => p.label),
            List.generate(size, (i) => 'Punto $i'),
          );
          expect(
            r.points.map((p) => p.latitude),
            route.map((p) => p.coordinate.latitude),
          );
          return record();
        };
        await repo.create(
          ExpeditionDraft(
            name: ' $name ',
            rover: RoverId.perseverance,
            points: route,
          ),
          nowUtc: now,
        );
        expect(writes, 1);
      });
    }

    test('unavailable authoritative region does not write', () async {
      var writes = 0;
      source.onInsert = (_) async {
        writes++;
        return record();
      };
      final unavailable = ExpeditionRepositoryImpl(
        source,
        loadPlanningRegion: (_) async => throw StateError('missing snapshot'),
      );
      await expectLater(
        unavailable.create(draft(), nowUtc: now),
        throwsA(failure(ExpeditionFailureKind.storage)),
      );
      expect(writes, 0);
    });
  });

  group('storage translation', () {
    final errors = <String, Object>{
      'DatabaseException': _FakeDatabaseException(),
      'StateError': StateError('closed'),
      'FormatException': const FormatException('bad'),
    };

    for (final entry in errors.entries) {
      test('list: ${entry.key} becomes storage', () {
        source.onFetchAll = () async => throw entry.value;
        expect(repo.list(), throwsA(failure(ExpeditionFailureKind.storage)));
      });
      test('findById: ${entry.key} becomes storage', () {
        source.onFetchById = (_) async => throw entry.value;
        expect(
          repo.findById(1),
          throwsA(failure(ExpeditionFailureKind.storage)),
        );
      });
      test('create: ${entry.key} becomes storage', () {
        source.onInsert = (_) async => throw entry.value;
        expect(
          repo.create(draft(), nowUtc: now),
          throwsA(failure(ExpeditionFailureKind.storage)),
        );
      });
      test('update: ${entry.key} becomes storage', () {
        source.onUpdate = (_) async => throw entry.value;
        expect(
          repo.update(draft(id: 1), nowUtc: now),
          throwsA(failure(ExpeditionFailureKind.storage)),
        );
      });
      test('delete: ${entry.key} becomes storage', () {
        source.onDelete = (_) async => throw entry.value;
        expect(repo.delete(1), throwsA(failure(ExpeditionFailureKind.storage)));
      });
    }

    test('unknown region id (mars) in a stored row becomes storage', () {
      source.onFetchAll = () async => [record(regionId: 'mars')];
      expect(repo.list(), throwsA(failure(ExpeditionFailureKind.storage)));
      source.onFetchById = (_) async => record(regionId: 'mars');
      expect(repo.findById(1), throwsA(failure(ExpeditionFailureKind.storage)));
    });

    test('corrupt coordinates in a stored row become storage', () {
      source.onFetchAll = () async => [record(lat: 95)];
      expect(repo.list(), throwsA(failure(ExpeditionFailureKind.storage)));
    });

    test('row without id becomes storage', () {
      source.onFetchAll = () async => [record(id: null)];
      expect(repo.list(), throwsA(failure(ExpeditionFailureKind.storage)));
    });

    test('storage message does not leak raw error text', () async {
      source.onFetchAll = () async => throw StateError('secret path /x/y');
      try {
        await repo.list();
        fail('expected failure');
      } on ExpeditionFailure catch (f) {
        expect(f.message, isNot(contains('secret')));
      }
    });
  });

  group('not found', () {
    test('findById null source result', () {
      source.onFetchById = (_) async => null;
      expect(
        repo.findById(9),
        throwsA(failure(ExpeditionFailureKind.notFound)),
      );
    });

    test('update null source result', () {
      source.onUpdate = (_) async => null;
      expect(
        repo.update(draft(id: 9), nowUtc: now),
        throwsA(failure(ExpeditionFailureKind.notFound)),
      );
    });

    test('delete false source result', () {
      source.onDelete = (_) async => false;
      expect(repo.delete(9), throwsA(failure(ExpeditionFailureKind.notFound)));
    });
  });

  group('passthrough and mapping', () {
    test('ExpeditionFailure is rethrown unchanged', () {
      const original = ExpeditionFailure(
        kind: ExpeditionFailureKind.validation,
        message: 'original',
        issues: [ExpeditionIssue(ExpeditionIssueKind.tooFewPoints)],
      );
      source.onFetchAll = () async => throw original;
      expect(repo.list(), throwsA(same(original)));
    });

    test('RegionChangeRejected becomes validation regionMismatch', () {
      source.onUpdate = (_) async => throw const RegionChangeRejected();
      expect(
        repo.update(draft(id: 1), nowUtc: now),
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
    });

    test(
      'create passes UTC ms for both timestamps and maps the result',
      () async {
        ExpeditionRecord? received;
        source.onInsert = (r) async {
          received = r;
          return ExpeditionRecord(
            id: 7,
            name: r.name,
            regionId: r.regionId,
            createdAtUtcMs: r.createdAtUtcMs,
            updatedAtUtcMs: r.updatedAtUtcMs,
            points: r.points,
          );
        };
        final saved = await repo.create(draft(), nowUtc: now);
        expect(received!.createdAtUtcMs, now.millisecondsSinceEpoch);
        expect(received!.updatedAtUtcMs, now.millisecondsSinceEpoch);
        expect(saved.id, 7);
        expect(saved.createdAtUtc, now);
        expect(saved.createdAtUtc.isUtc, isTrue);
      },
    );

    test('create rejects a draft with an id; update requires one', () {
      expect(() => repo.create(draft(id: 3), nowUtc: now), throwsArgumentError);
      expect(() => repo.update(draft(), nowUtc: now), throwsArgumentError);
    });

    test('list maps all records in source order', () async {
      source.onFetchAll = () async => [record(id: 2), record(id: 1)];
      final list = await repo.list();
      expect(list.map((e) => e.id), [2, 1]);
    });
  });
}
