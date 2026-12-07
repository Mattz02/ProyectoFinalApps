import 'dart:async';
import 'dart:math' as math;

import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/entities/rover_region.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/errors/rover_failure.dart';
import 'package:explorador_marte/domain/repositories/expedition_repository.dart';
import 'package:explorador_marte/domain/repositories/rover_repository.dart';
import 'package:explorador_marte/domain/usecases/load_rover_region.dart';
import 'package:explorador_marte/domain/usecases/save_expedition.dart';
import 'package:explorador_marte/presentation/viewmodels/expedition_editor_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Synthetic Jezero-like fixture (not NASA data).
RoverRegion syntheticJezero() => RoverRegion(
  rover: RoverId.perseverance,
  traverses: <List<GeoCoordinate>>[
    <GeoCoordinate>[
      GeoCoordinate(latitude: 18.4400, longitude: 77.4450),
      GeoCoordinate(latitude: 18.4500, longitude: 77.4550),
    ],
  ],
  waypoints: <RoverWaypoint>[
    RoverWaypoint(
      id: 'p_0',
      coordinate: GeoCoordinate(latitude: 18.4400, longitude: 77.4450),
      sol: 0,
    ),
    RoverWaypoint(
      id: 'p_1',
      coordinate: GeoCoordinate(latitude: 18.4500, longitude: 77.4550),
      sol: 9,
    ),
  ],
  sources: const <DataProvenance>[
    DataProvenance(
      label: 'Sintético',
      sourceUrl: 'https://example.invalid/synthetic',
      credit: 'Fixture sintético de prueba',
      snapshotLabel: 'sintético',
      coordinateReference:
          'Marte · latitud planetocéntrica y longitud este (°)',
    ),
  ],
);

final class FakeRoverRepository implements RoverRepository {
  FakeRoverRepository([this.handler]);

  Future<RoverRegion> Function(RoverId rover)? handler;

  @override
  Future<RoverRegion> load(RoverId rover) async {
    if (handler != null) return handler!(rover);
    return syntheticJezero();
  }
}

final class FakeExpeditionRepository implements ExpeditionRepository {
  int createCalls = 0;
  int updateCalls = 0;
  final List<ExpeditionDraft> written = [];
  final List<int?> updatedIds = [];
  Object? failWith;
  Completer<void>? gate;
  int _nextId = 1;
  final Map<int, Expedition> _store = {};

  Expedition _build(
    ExpeditionDraft d,
    int id,
    DateTime created,
    DateTime now,
  ) => Expedition(
    id: id,
    name: d.name,
    rover: d.rover,
    points: d.points,
    createdAtUtc: created,
    updatedAtUtc: now,
  );

  @override
  Future<Expedition> create(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) async {
    createCalls++;
    if (gate != null) await gate!.future;
    if (failWith != null) throw failWith!;
    written.add(draft);
    final saved = _build(draft, _nextId++, nowUtc, nowUtc);
    _store[saved.id] = saved;
    return saved;
  }

  @override
  Future<Expedition> update(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) async {
    updateCalls++;
    updatedIds.add(draft.id);
    if (failWith != null) throw failWith!;
    written.add(draft);
    final saved = _build(
      draft,
      draft.id!,
      _store[draft.id!]!.createdAtUtc,
      nowUtc,
    );
    _store[saved.id] = saved;
    return saved;
  }

  @override
  Future<void> delete(int id) async => _store.remove(id);

  @override
  Future<Expedition> findById(int id) async => _store[id]!;

  @override
  Future<List<Expedition>> list() async => _store.values.toList();
}

final DateTime fixedTime = DateTime.utc(2026, 12, 6, 12);

GeoCoordinate at(double lat, double lon) =>
    GeoCoordinate(latitude: lat, longitude: lon);

const double kmPerDegree = 3389.5 * math.pi / 180;

void main() {
  late FakeRoverRepository roverRepo;
  late FakeExpeditionRepository expRepo;
  late ExpeditionEditorViewModel vm;

  setUp(() async {
    roverRepo = FakeRoverRepository();
    expRepo = FakeExpeditionRepository();
    vm = ExpeditionEditorViewModel(
      loadRegion: LoadRoverRegion(roverRepo),
      saveExpedition: SaveExpedition(expRepo, clock: () => fixedTime),
    );
    addTearDown(vm.dispose);
    await vm.initialize();
  });

  // Three points on the same meridian: independent analytic oracle.
  void addMeridianRoute() {
    expect(vm.addPoint(at(18.44, 77.45)), AddPointResult.added);
    expect(vm.addPoint(at(18.45, 77.45)), AddPointResult.added);
    expect(vm.addPoint(at(18.47, 77.45)), AddPointResult.added);
  }

  List<double> lats() => vm.points.map((p) => p.coordinate.latitude).toList();

  group('load', () {
    test(
      'initialize reaches ready with a planning region from the snapshot',
      () {
        expect(vm.status, EditorStatus.ready);
        expect(vm.planningRegion, isNotNull);
        expect(vm.planningRegion!.rover, RoverId.perseverance);
        expect(vm.planningRegion!.contains(at(18.445, 77.45)), isTrue);
        expect(vm.planningRegion!.contains(at(19.5, 77.45)), isFalse);
      },
    );

    test('load failure gives error and retryLoad recovers', () async {
      var fail = true;
      final repo = FakeRoverRepository((rover) async {
        if (fail) {
          throw const RoverFailure(
            kind: RoverFailureKind.unavailable,
            message: 'sin datos',
          );
        }
        return syntheticJezero();
      });
      final other = ExpeditionEditorViewModel(
        loadRegion: LoadRoverRegion(repo),
        saveExpedition: SaveExpedition(expRepo),
      );
      addTearDown(other.dispose);
      await other.initialize();
      expect(other.status, EditorStatus.error);
      expect(other.loadError, isNotEmpty);
      expect(other.planningRegion, isNull);
      fail = false;
      await other.retryLoad();
      expect(other.status, EditorStatus.ready);
      expect(other.planningRegion, isNotNull);
    });
  });

  group('addPoint', () {
    test('inside region keeps numbered order', () {
      vm.addPoint(at(18.44, 77.45));
      vm.addPoint(at(18.45, 77.45));
      expect(vm.points.length, 2);
      expect(lats(), [18.44, 18.45]);
    });

    test('outside region is rejected without change', () {
      vm.addPoint(at(18.44, 77.45));
      expect(vm.addPoint(at(19.5, 77.45)), AddPointResult.outsideRegion);
      expect(vm.points.length, 1);
      expect(vm.canUndo, isTrue);
      vm.undo();
      expect(vm.canUndo, isFalse); // the rejected add left no undo step
    });

    test('201st point is rejected at the 200 limit', () {
      for (var i = 0; i < 200; i++) {
        expect(vm.addPoint(at(18.44 + i * 1e-5, 77.45)), AddPointResult.added);
      }
      expect(vm.isAtPointLimit, isTrue);
      expect(vm.addPoint(at(18.445, 77.45)), AddPointResult.limitReached);
      expect(vm.points.length, 200);
    });
  });

  group('measurement (AC05/AC06)', () {
    test('legs = n-1 and total = sum, matching the meridian oracle', () {
      addMeridianRoute();
      final legs = vm.measurement.legsKm;
      expect(legs.length, 2);
      expect(legs[0], closeTo(kmPerDegree * 0.01, 1e-9));
      expect(legs[1], closeTo(kmPerDegree * 0.02, 1e-9));
      expect(vm.measurement.totalKm, closeTo(legs[0] + legs[1], 1e-12));
      expect(vm.measurement.totalKm, closeTo(kmPerDegree * 0.03, 1e-9));
    });

    test('remove updates legs and total together', () {
      addMeridianRoute();
      vm.removePoint(1); // 18.44 -> 18.47
      expect(vm.measurement.legsKm.length, 1);
      expect(vm.measurement.legsKm.single, closeTo(kmPerDegree * 0.03, 1e-9));
      expect(vm.measurement.totalKm, closeTo(kmPerDegree * 0.03, 1e-9));
    });

    test('move updates legs and total: 18.45,18.44,18.47', () {
      addMeridianRoute();
      vm.movePoint(1, 0);
      expect(lats(), [18.45, 18.44, 18.47]);
      expect(vm.measurement.legsKm[0], closeTo(kmPerDegree * 0.01, 1e-9));
      expect(vm.measurement.legsKm[1], closeTo(kmPerDegree * 0.03, 1e-9));
      expect(vm.measurement.totalKm, closeTo(kmPerDegree * 0.04, 1e-9));
    });

    test('reverse flips legs and preserves total', () {
      addMeridianRoute();
      final before = vm.measurement.totalKm;
      vm.reverseRoute();
      expect(lats(), [18.47, 18.45, 18.44]);
      expect(vm.measurement.legsKm[0], closeTo(kmPerDegree * 0.02, 1e-9));
      expect(vm.measurement.legsKm[1], closeTo(kmPerDegree * 0.01, 1e-9));
      expect(vm.measurement.totalKm, closeTo(before, 1e-9));
    });
  });

  group('undo and dirty state', () {
    test('canUndo is false at the start and isDirty false', () {
      expect(vm.canUndo, isFalse);
      expect(vm.isDirty, isFalse);
      expect(vm.undo(), isFalse);
    });

    test('undo restores the exact previous order after each edit kind', () {
      addMeridianRoute();
      vm.addPoint(at(18.48, 77.45));
      expect(lats(), [18.44, 18.45, 18.47, 18.48]);
      vm.undo();
      expect(lats(), [18.44, 18.45, 18.47]);

      vm.removePoint(0);
      expect(lats(), [18.45, 18.47]);
      vm.undo();
      expect(lats(), [18.44, 18.45, 18.47]);

      vm.movePoint(2, 0);
      expect(lats(), [18.47, 18.44, 18.45]);
      vm.undo();
      expect(lats(), [18.44, 18.45, 18.47]);

      vm.reverseRoute();
      expect(lats(), [18.47, 18.45, 18.44]);
      vm.undo();
      expect(lats(), [18.44, 18.45, 18.47]);
      expect(vm.measurement.totalKm, closeTo(kmPerDegree * 0.03, 1e-9));
    });

    test('isDirty after edits and clean after successful save', () async {
      addMeridianRoute();
      expect(vm.isDirty, isTrue);
      vm.setName('Ruta A');
      expect(await vm.save(), isNotNull);
      expect(vm.isDirty, isFalse);
    });
  });

  group('save', () {
    test('blank name returns null with issues and no write', () async {
      addMeridianRoute();
      expect(await vm.save(), isNull);
      expect(
        vm.issues.map((i) => i.kind),
        contains(ExpeditionIssueKind.nameEmpty),
      );
      expect(expRepo.createCalls + expRepo.updateCalls, 0);
    });

    test('a single point returns null with issues and no write', () async {
      vm.setName('Ruta');
      vm.addPoint(at(18.44, 77.45));
      expect(await vm.save(), isNull);
      expect(vm.issues, isNotEmpty);
      expect(expRepo.createCalls + expRepo.updateCalls, 0);
    });

    test('create once, then update with the same id (no duplicate)', () async {
      vm.setName('Ruta');
      addMeridianRoute();
      final first = await vm.save();
      expect(first, isNotNull);
      expect(expRepo.createCalls, 1);
      expect(vm.expeditionId, first!.id);

      vm.addPoint(at(18.48, 77.45));
      final second = await vm.save();
      expect(second!.id, first.id);
      expect(expRepo.createCalls, 1);
      expect(expRepo.updateCalls, 1);
      expect(expRepo.updatedIds.single, first.id);
    });

    test('storage failure keeps draft and sets saveError', () async {
      vm.setName('Ruta');
      addMeridianRoute();
      expRepo.failWith = const ExpeditionFailure(
        kind: ExpeditionFailureKind.storage,
        message: 'disk full',
      );
      final before = lats();
      expect(await vm.save(), isNull);
      expect(vm.saveError, isNotNull);
      expect(lats(), before);
      expect(vm.isSaving, isFalse);
      expect(vm.isDirty, isTrue);
    });

    test('concurrent double save writes only once', () async {
      vm.setName('Ruta');
      addMeridianRoute();
      expRepo.gate = Completer<void>();
      final a = vm.save();
      final b = vm.save();
      expect(await b, isNull); // rejected while the first is in flight
      expRepo.gate!.complete();
      expect(await a, isNotNull);
      expect(expRepo.createCalls, 1);
      expect(expRepo.updateCalls, 0);
    });
  });

  group('selectRover', () {
    test('allowed only while the route is empty', () async {
      roverRepo.handler = (rover) async => rover == RoverId.curiosity
          ? RoverRegion(
              rover: RoverId.curiosity,
              traverses: <List<GeoCoordinate>>[
                <GeoCoordinate>[at(-4.5895, 137.4416), at(-4.5910, 137.4430)],
              ],
              waypoints: const <RoverWaypoint>[],
              sources: const <DataProvenance>[],
            )
          : syntheticJezero();
      vm.addPoint(at(18.44, 77.45));
      await vm.selectRover(RoverId.curiosity);
      expect(vm.rover, RoverId.perseverance);
      expect(vm.canChangeRover, isFalse);

      vm.removePoint(0);
      await vm.selectRover(RoverId.curiosity);
      expect(vm.rover, RoverId.curiosity);
      expect(vm.planningRegion!.rover, RoverId.curiosity);
    });
  });
}
