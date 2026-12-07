import 'dart:math' as math;

import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/mission_budget.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/usecases/compare_expeditions.dart';
import 'package:flutter_test/flutter_test.dart';

Expedition route(int id, double arc, {RoverId rover = RoverId.perseverance}) =>
    Expedition(
      id: id,
      name: 'Mismo nombre',
      rover: rover,
      createdAtUtc: DateTime.utc(2026),
      updatedAtUtc: DateTime.utc(2026),
      points: [
        ExpeditionPoint(coordinate: GeoCoordinate(latitude: 0, longitude: 0)),
        ExpeditionPoint(coordinate: GeoCoordinate(latitude: 0, longitude: arc)),
      ],
    );

void main() {
  const compare = CompareExpeditions();
  final assumptions = MissionBudgetAssumptions(
    speedKmH: 2,
    maxTravelHours: 40,
    reservePercent: 25,
  );
  const oneDegreeKm = 3389.5 * math.pi / 180;

  test('AC16 compares with one set of assumptions, B minus A', () {
    final result = compare(route(1, 1), route(2, 2), assumptions);
    expect(result.a.distanceKm, closeTo(oneDegreeKm, 1e-9));
    expect(result.b.distanceKm, closeTo(2 * oneDegreeKm, 1e-9));
    expect(result.a.pointCount, 2);
    expect(result.a.estimate.usableHours, 30);
    expect(result.b.estimate.usableHours, 30);
    expect(result.deltaDistanceKm, closeTo(oneDegreeKm, 1e-9));
    expect(result.deltaMovingHours, closeTo(oneDegreeKm / 2, 1e-9));
    final reverse = compare(route(2, 2), route(1, 1), assumptions);
    expect(reverse.deltaDistanceKm, closeTo(-oneDegreeKm, 1e-9));
    expect(reverse.deltaMovingHours, closeTo(-oneDegreeKm / 2, 1e-9));
    expect(compare(route(1, 1), route(2, 1), assumptions).deltaMovingHours, 0);
  });

  test('AC16 rejects a duplicate saved ID and a different region', () {
    expect(
      () => compare(route(1, 1), route(1, 2), assumptions),
      throwsArgumentError,
    );
    expect(
      () => compare(
        route(1, 1),
        route(2, 2, rover: RoverId.curiosity),
        assumptions,
      ),
      throwsArgumentError,
    );
  });
}
