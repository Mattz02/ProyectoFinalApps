import 'dart:async';
import 'dart:math' as math;

import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/repositories/expedition_repository.dart';
import 'package:explorador_marte/domain/usecases/delete_expedition.dart';
import 'package:explorador_marte/domain/usecases/list_expeditions.dart';
import 'package:explorador_marte/presentation/viewmodels/expeditions_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Controllable in-memory repository for list/delete behavior.
final class ListFakeRepository implements ExpeditionRepository {
  ListFakeRepository([List<Expedition> initial = const []])
    : items = [...initial];

  final List<Expedition> items;
  Object? listError;
  Object? deleteError;
  Completer<void>? listGate;
  int listCalls = 0;
  int deleteCalls = 0;
  final List<int> deletedIds = [];

  @override
  Future<List<Expedition>> list() async {
    listCalls++;
    final gate = listGate;
    if (gate != null) await gate.future;
    if (listError != null) throw listError!;
    return [...items];
  }

  @override
  Future<void> delete(int id) async {
    deleteCalls++;
    deletedIds.add(id);
    if (deleteError != null) throw deleteError!;
    items.removeWhere((e) => e.id == id);
  }

  @override
  Future<Expedition> findById(int id) async =>
      items.firstWhere((e) => e.id == id);

  @override
  Future<Expedition> create(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) => throw UnimplementedError();

  @override
  Future<Expedition> update(
    ExpeditionDraft draft, {
    required DateTime nowUtc,
  }) => throw UnimplementedError();
}

GeoCoordinate coord(double lat, double lon) =>
    GeoCoordinate(latitude: lat, longitude: lon);

Expedition buildExpedition(
  int id,
  String name, {
  RoverId rover = RoverId.perseverance,
  List<double> lats = const [18.40, 18.45],
}) => Expedition(
  id: id,
  name: name,
  rover: rover,
  points: [
    for (final lat in lats) ExpeditionPoint(coordinate: coord(lat, 77.45)),
  ],
  createdAtUtc: DateTime.utc(2026, 12, 6, 10),
  updatedAtUtc: DateTime.utc(2026, 12, 6, 11, id),
);

ExpeditionsViewModel buildViewModel(ListFakeRepository repo) =>
    ExpeditionsViewModel(
      listExpeditions: ListExpeditions(repo),
      deleteExpedition: DeleteExpedition(repo),
    );

void main() {
  late ListFakeRepository repo;
  late ExpeditionsViewModel vm;
  late List<ExpeditionsStatus> seen;

  void start([List<Expedition> initial = const []]) {
    repo = ListFakeRepository(initial);
    vm = buildViewModel(repo);
    seen = [];
    vm.addListener(() => seen.add(vm.status));
    addTearDown(vm.dispose);
  }

  group('load', () {
    test('starts loading and reaches empty', () async {
      start();
      expect(vm.status, ExpeditionsStatus.loading);
      await vm.load();
      expect(seen, contains(ExpeditionsStatus.loading));
      expect(vm.status, ExpeditionsStatus.empty);
      expect(vm.expeditions, isEmpty);
    });

    test('reaches ready with the repository order', () async {
      start([buildExpedition(2, 'B'), buildExpedition(1, 'A')]);
      final future = vm.load();
      expect(vm.status, ExpeditionsStatus.loading);
      await future;
      expect(vm.status, ExpeditionsStatus.ready);
      expect(vm.expeditions.map((e) => e.id), [2, 1]);
      expect(vm.errorMessage, isNull);
    });

    test('error is shown and refresh recovers', () async {
      start([buildExpedition(1, 'A')]);
      repo.listError = StateError('db down');
      await vm.load();
      expect(vm.status, ExpeditionsStatus.error);
      expect(vm.errorMessage, isNotNull);
      expect(vm.errorMessage, contains('expediciones'));

      repo.listError = null;
      await vm.refresh();
      expect(vm.status, ExpeditionsStatus.ready);
      expect(vm.errorMessage, isNull);
      expect(vm.expeditions, hasLength(1));
    });

    test('refresh keeps old data visible without a loading flash', () async {
      start([buildExpedition(1, 'A')]);
      await vm.load();
      seen.clear();

      repo.items.add(buildExpedition(2, 'B'));
      repo.listGate = Completer<void>();
      final refreshing = vm.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(vm.status, ExpeditionsStatus.ready);
      expect(vm.expeditions.map((e) => e.id), [1]);

      repo.listGate!.complete();
      await refreshing;
      expect(vm.expeditions.map((e) => e.id), [1, 2]);
      expect(seen, isNot(contains(ExpeditionsStatus.loading)));
    });
  });

  group('delete', () {
    test('success returns null and removes the item after reload', () async {
      start([buildExpedition(1, 'A'), buildExpedition(2, 'B')]);
      await vm.load();
      final result = await vm.delete(1);
      expect(result, isNull);
      expect(repo.deletedIds, [1]);
      expect(vm.expeditions.map((e) => e.id), [2]);
      expect(vm.isDeleting(1), isFalse);
    });

    test('deleting the last item leaves the empty state', () async {
      start([buildExpedition(1, 'A')]);
      await vm.load();
      expect(await vm.delete(1), isNull);
      expect(vm.status, ExpeditionsStatus.empty);
    });

    test(
      'storage failure returns a Spanish message and keeps the item',
      () async {
        start([buildExpedition(1, 'A')]);
        await vm.load();
        repo.deleteError = const ExpeditionFailure(
          kind: ExpeditionFailureKind.storage,
          message: 'x',
        );
        final result = await vm.delete(1);
        expect(result, 'No se pudo eliminar la expedición. Reintenta.');
        expect(vm.expeditions.map((e) => e.id), [1]);
        expect(vm.status, ExpeditionsStatus.ready);
        expect(vm.isDeleting(1), isFalse);
      },
    );

    test(
      'unexpected error also returns a message and keeps the item',
      () async {
        start([buildExpedition(1, 'A')]);
        await vm.load();
        repo.deleteError = StateError('boom');
        final result = await vm.delete(1);
        expect(result, isNotNull);
        expect(vm.expeditions, hasLength(1));
      },
    );

    test('notFound reports already deleted and reloads', () async {
      start([buildExpedition(1, 'A')]);
      await vm.load();
      repo.items.clear();
      repo.deleteError = const ExpeditionFailure(
        kind: ExpeditionFailureKind.notFound,
        message: 'x',
      );
      final result = await vm.delete(1);
      expect(result, 'La expedición ya había sido eliminada.');
      expect(vm.status, ExpeditionsStatus.empty);
    });
  });

  group('totalKmOf', () {
    test('equals the sum of meridian legs (independent oracle)', () async {
      final lats = [18.40, 18.45, 18.47, 18.43];
      start([buildExpedition(1, 'A', lats: lats)]);
      await vm.load();
      const kmPerDegree = 3389.5 * math.pi / 180;
      var expected = 0.0;
      for (var i = 0; i + 1 < lats.length; i++) {
        expected += kmPerDegree * (lats[i + 1] - lats[i]).abs();
      }
      expect(vm.totalKmOf(vm.expeditions.single), closeTo(expected, 1e-6));
    });
  });
}
