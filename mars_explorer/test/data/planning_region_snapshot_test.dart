import 'package:explorador_marte/data/datasources/rover_asset_datasource.dart';
import 'package:explorador_marte/data/repositories/rover_repository_impl.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/planning_region.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent oracle: computed in Python directly from the raw pinned
/// GeoJSON (all traverse vertices + waypoints, [lon, lat] axis order
/// confirmed against the waypoint `lon`/`lat` properties), with the 2 km
/// margin on a 3389.5 km sphere: latitude ± 2/(R·π/180) degrees and
/// longitude ± 2/(R·π/180·cos(max|lat|)) degrees. Skill `mars-data-testing`
/// invoked natively in Claude Code when deriving these values (2026-12-06).
const _oracle = {
  RoverId.perseverance: (
    south: 18.386161723826177,
    north: 18.53347128617382,
    west: 77.18112851263734,
    east: 77.49879034736266,
  ),
  RoverId.curiosity: (
    south: -4.86141612717382,
    north: -4.555329082826179,
    west: 137.31878373423393,
    east: 137.48341406576606,
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = RoverRepositoryImpl(RoverAssetDataSource(rootBundle));

  for (final rover in RoverId.values) {
    group('PlanningRegion from the real ${rover.name} snapshot', () {
      late PlanningRegion region;
      final expected = _oracle[rover]!;

      setUpAll(() async {
        region = PlanningRegion.fromSnapshot(await repository.load(rover));
      });

      test('matches the independent Python extent within 1e-9 degrees', () {
        expect(region.rover, rover);
        expect(region.bounds.south, closeTo(expected.south, 1e-9));
        expect(region.bounds.north, closeTo(expected.north, 1e-9));
        expect(region.bounds.west, closeTo(expected.west, 1e-9));
        expect(region.bounds.east, closeTo(expected.east, 1e-9));
      });

      test('accepts a point just inside each edge and rejects one beyond', () {
        const eps = 1e-6;
        final midLat = (expected.south + expected.north) / 2;
        final midLon = (expected.west + expected.east) / 2;
        GeoCoordinate at(double lat, double lon) =>
            GeoCoordinate(latitude: lat, longitude: lon);
        expect(region.contains(at(expected.north - eps, midLon)), isTrue);
        expect(region.contains(at(expected.north + eps, midLon)), isFalse);
        expect(region.contains(at(expected.south + eps, midLon)), isTrue);
        expect(region.contains(at(expected.south - eps, midLon)), isFalse);
        expect(region.contains(at(midLat, expected.west + eps)), isTrue);
        expect(region.contains(at(midLat, expected.west - eps)), isFalse);
        expect(region.contains(at(midLat, expected.east - eps)), isTrue);
        expect(region.contains(at(midLat, expected.east + eps)), isFalse);
      });
    });
  }

  test(
    'the two rover regions do not overlap (no cross-region routes)',
    () async {
      final jezero = PlanningRegion.fromSnapshot(
        await repository.load(RoverId.perseverance),
      );
      final gale = PlanningRegion.fromSnapshot(
        await repository.load(RoverId.curiosity),
      );
      final galeCenter = GeoCoordinate(
        latitude: (gale.bounds.south + gale.bounds.north) / 2,
        longitude: (gale.bounds.west + gale.bounds.east) / 2,
      );
      final jezeroCenter = GeoCoordinate(
        latitude: (jezero.bounds.south + jezero.bounds.north) / 2,
        longitude: (jezero.bounds.west + jezero.bounds.east) / 2,
      );
      expect(jezero.contains(galeCenter), isFalse);
      expect(gale.contains(jezeroCenter), isFalse);
    },
  );
}
