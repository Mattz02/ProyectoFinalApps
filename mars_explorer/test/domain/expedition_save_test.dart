import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/planning_region.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/repositories/expedition_repository.dart';
import 'package:explorador_marte/domain/usecases/save_expedition.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hand-written fake that records calls; no mocking packages.
class FakeExpeditionRepository implements ExpeditionRepository {
  final List<(ExpeditionDraft, DateTime)> creates = [];
  final List<(ExpeditionDraft, DateTime)> updates = [];
  ExpeditionFailure? failure;

  Expedition _build(ExpeditionDraft d, int id, DateTime now) => Expedition(
    id: id,
    name: d.name,
    rover: d.rover,
    points: d.points,
    createdAtUtc: now,
    updatedAtUtc: now,
  );

  @override
  Future<Expedition> create(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) async {
    creates.add((draft, nowUtc));
    if (failure != null) throw failure!;
    return _build(draft, 1, nowUtc);
  }

  @override
  Future<Expedition> update(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) async {
    updates.add((draft, nowUtc));
    if (failure != null) throw failure!;
    return _build(draft, draft.id!, nowUtc);
  }

  @override
  Future<void> delete(int id) async => throw UnimplementedError('unused');

  @override
  Future<Expedition> findById(int id) async =>
      throw UnimplementedError('unused');

  @override
  Future<List<Expedition>> list() async => throw UnimplementedError('unused');
}

ExpeditionPoint _p(double lat, double lon) => ExpeditionPoint(
  coordinate: GeoCoordinate(latitude: lat, longitude: lon),
);

PlanningRegion _region() => PlanningRegion(
  rover: RoverId.perseverance,
  bounds: GeoBounds(south: 18, north: 19, west: 77, east: 78),
);

ExpeditionDraft _draft({int? id, String name = '  Ruta A  '}) =>
    ExpeditionDraft(
      id: id,
      name: name,
      rover: RoverId.perseverance,
      points: [_p(18.5, 77.1), _p(18.6, 77.2), _p(18.7, 77.3)],
    );

void main() {
  // Non-UTC on purpose: the use case must convert to UTC.
  final localClock = DateTime(2026, 12, 6, 10, 30);

  late FakeExpeditionRepository repo;
  late SaveExpedition save;

  setUp(() {
    repo = FakeExpeditionRepository();
    save = SaveExpedition(repo, clock: () => localClock);
  });

  group('Given an invalid draft (AC07)', () {
    test(
      'then ExpeditionFailure(validation) with issues and no write',
      () async {
        Object? error;
        try {
          await save(_draft(name: '   '), _region());
        } catch (e) {
          error = e;
        }
        expect(error, isA<ExpeditionFailure>());
        final failure = error as ExpeditionFailure;
        expect(failure.kind, ExpeditionFailureKind.validation);
        expect(failure.issues, isNotEmpty);
        expect(
          failure.issues.map((i) => i.kind),
          contains(ExpeditionIssueKind.nameEmpty),
        );
        expect(repo.creates, isEmpty);
        expect(repo.updates, isEmpty);
      },
    );

    test('with an existing id, update is not called either', () async {
      await expectLater(
        save(_draft(id: 3, name: ''), _region()),
        throwsA(
          isA<ExpeditionFailure>().having(
            (f) => f.kind,
            'kind',
            ExpeditionFailureKind.validation,
          ),
        ),
      );
      expect(repo.creates, isEmpty);
      expect(repo.updates, isEmpty);
    });
  });

  group('Given a valid new draft (id null)', () {
    test('then create is called once with trimmed name and UTC time', () async {
      final result = await save(_draft(), _region());

      expect(repo.updates, isEmpty);
      expect(repo.creates, hasLength(1));
      final (sent, now) = repo.creates.single;
      expect(sent.id, isNull);
      expect(sent.name, 'Ruta A');
      expect(sent.rover, RoverId.perseverance);
      expect(sent.points, hasLength(3));
      expect(sent.points.first.coordinate.latitude, 18.5);
      expect(sent.points.last.coordinate.longitude, 77.3);
      expect(now.isUtc, isTrue);
      expect(now, localClock.toUtc());
      expect(result.name, 'Ruta A');
    });
  });

  group('Given a valid draft with an id (AC09)', () {
    test('then update is called, not create, with trimmed name', () async {
      final result = await save(_draft(id: 7), _region());

      expect(repo.creates, isEmpty);
      expect(repo.updates, hasLength(1));
      final (sent, now) = repo.updates.single;
      expect(sent.id, 7);
      expect(sent.name, 'Ruta A');
      expect(now.isUtc, isTrue);
      expect(now, localClock.toUtc());
      expect(result.id, 7);
    });
  });

  group('Given repository failures', () {
    test('create failure propagates unchanged', () async {
      const failure = ExpeditionFailure(
        kind: ExpeditionFailureKind.storage,
        message: 'disk full',
      );
      repo.failure = failure;
      await expectLater(save(_draft(), _region()), throwsA(same(failure)));
    });

    test('update notFound propagates unchanged', () async {
      const failure = ExpeditionFailure(
        kind: ExpeditionFailureKind.notFound,
        message: 'missing',
      );
      repo.failure = failure;
      await expectLater(save(_draft(id: 9), _region()), throwsA(same(failure)));
    });
  });
}
