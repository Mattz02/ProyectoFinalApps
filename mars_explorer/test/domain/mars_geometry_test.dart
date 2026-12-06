import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/services/geometry/mars_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

double _shortestLongitudeDeltaDeg(double a, double b) {
  var delta = (a - b) % 360.0;
  if (delta >= 180.0) delta -= 360.0;
  if (delta < -180.0) delta += 360.0;
  return delta.abs();
}

void main() {
  // Independent analytical constants derived for Mars mean radius R = 3389.5 km:
  // 1 degree arc = 3389.5 * pi / 180 = 59.1579349963478 km
  // Quarter circumference = 3389.5 * pi / 2 = 5324.214149671302 km
  // Half circumference = 3389.5 * pi = 10648.428299342604 km
  const oneDegreeArcKm = 59.1579349963478;
  const quarterCircumferenceKm = 5324.214149671302;
  const halfCircumferenceKm = 10648.428299342604;

  group('marsDistanceKm', () {
    test('returns zero for identical coordinates', () {
      final point = GeoCoordinate(latitude: 18.38, longitude: 77.45);

      expect(marsDistanceKm(point, point), 0.0);
    });

    test('is symmetric for oblique coordinates', () {
      final jezero = GeoCoordinate(latitude: 18.38, longitude: 77.45);
      final gale = GeoCoordinate(latitude: -4.6, longitude: -137.4);

      expect(
        marsDistanceKm(jezero, gale),
        closeTo(marsDistanceKm(gale, jezero), 1e-12),
      );
    });

    test(
      'matches analytical equatorial 1 degree and quarter circumference arcs',
      () {
        final eqStart = GeoCoordinate(latitude: 0.0, longitude: 0.0);
        final eqOneDeg = GeoCoordinate(latitude: 0.0, longitude: 1.0);
        final northPole = GeoCoordinate(latitude: 90.0, longitude: 0.0);
        final eqWest = GeoCoordinate(latitude: 0.0, longitude: -45.0);
        final eqEast = GeoCoordinate(latitude: 0.0, longitude: 45.0);

        expect(
          marsDistanceKm(eqStart, eqOneDeg),
          closeTo(oneDegreeArcKm, 1e-9),
        );
        expect(
          marsDistanceKm(eqStart, northPole),
          closeTo(quarterCircumferenceKm, 1e-9),
        );
        expect(
          marsDistanceKm(eqWest, eqEast),
          closeTo(quarterCircumferenceKm, 1e-9),
        );
      },
    );

    test(
      'uses shortest signed longitude difference across the antimeridian',
      () {
        final eqEastEdge = GeoCoordinate(latitude: 0.0, longitude: 179.9);
        final eqWestEdge = GeoCoordinate(latitude: 0.0, longitude: -179.9);
        // 0.2 degrees along Mars equator = 0.2 * 59.1579349963478 = 11.83158699926956 km
        expect(
          marsDistanceKm(eqEastEdge, eqWestEdge),
          closeTo(11.83158699926956, 1e-9),
        );

        final lat10East = GeoCoordinate(latitude: 10.0, longitude: 179.5);
        final lat10West = GeoCoordinate(latitude: 10.0, longitude: -179.5);
        final lat10RefA = GeoCoordinate(latitude: 10.0, longitude: -0.5);
        final lat10RefB = GeoCoordinate(latitude: 10.0, longitude: 0.5);

        // Independent value: 2 * 3389.5 * asin(cos(10 deg) * sin(0.5 deg)) = 58.259170716 km
        expect(
          marsDistanceKm(lat10East, lat10West),
          closeTo(58.259170716, 1e-6),
        );
        expect(
          marsDistanceKm(lat10East, lat10West),
          closeTo(marsDistanceKm(lat10RefA, lat10RefB), 1e-12),
        );
      },
    );

    test('handles poles and antipodal points without NaN', () {
      final northA = GeoCoordinate(latitude: 90.0, longitude: 0.0);
      final northB = GeoCoordinate(latitude: 90.0, longitude: -120.0);
      final south = GeoCoordinate(latitude: -90.0, longitude: 0.0);
      final eq0 = GeoCoordinate(latitude: 0.0, longitude: 0.0);
      final eqAntipode = GeoCoordinate(latitude: 0.0, longitude: -180.0);
      final obliqueA = GeoCoordinate(latitude: 30.0, longitude: 45.0);
      final obliqueAntipode = GeoCoordinate(latitude: -30.0, longitude: -135.0);

      expect(marsDistanceKm(northA, northB), closeTo(0.0, 1e-12));
      expect(marsDistanceKm(northA, south), closeTo(halfCircumferenceKm, 1e-9));
      expect(
        marsDistanceKm(eq0, eqAntipode),
        closeTo(halfCircumferenceKm, 1e-9),
      );
      expect(
        marsDistanceKm(obliqueA, obliqueAntipode),
        closeTo(halfCircumferenceKm, 1e-9),
      );
    });

    test('preserves additive meridian distance across multi-leg points', () {
      final a = GeoCoordinate(latitude: 0.0, longitude: 0.0);
      final b = GeoCoordinate(latitude: 10.0, longitude: 0.0);
      final c = GeoCoordinate(latitude: 25.0, longitude: 0.0);

      final legSum = marsDistanceKm(a, b) + marsDistanceKm(b, c);
      expect(legSum, closeTo(25.0 * oneDegreeArcKm, 1e-9));
      expect(marsDistanceKm(a, c), closeTo(legSum, 1e-9));
    });
  });

  group('LocalMarsProjection', () {
    test('rejects singular origins at north and south poles', () {
      expect(
        () =>
            LocalMarsProjection(GeoCoordinate(latitude: 90.0, longitude: 0.0)),
        throwsArgumentError,
      );
      expect(
        () => LocalMarsProjection(
          GeoCoordinate(latitude: -90.0, longitude: 45.0),
        ),
        throwsArgumentError,
      );
    });

    test(
      'projects east as +x and north as +y in km with cos(lat0) scaling',
      () {
        final eqOrigin = GeoCoordinate(latitude: 0.0, longitude: 0.0);
        final eqProj = LocalMarsProjection(eqOrigin);

        final originXY = eqProj.project(eqOrigin);
        expect(originXY.x, 0.0);
        expect(originXY.y, 0.0);

        final east1Deg = eqProj.project(
          GeoCoordinate(latitude: 0.0, longitude: 1.0),
        );
        expect(east1Deg.x, closeTo(oneDegreeArcKm, 1e-9));
        expect(east1Deg.y, closeTo(0.0, 1e-12));

        final north1Deg = eqProj.project(
          GeoCoordinate(latitude: 1.0, longitude: 0.0),
        );
        expect(north1Deg.x, closeTo(0.0, 1e-12));
        expect(north1Deg.y, closeTo(oneDegreeArcKm, 1e-9));

        // At 60 degrees latitude, cos(60 deg) = 0.5 -> 1 deg east = 0.5 * 59.1579349963478 km
        final lat60Origin = GeoCoordinate(latitude: 60.0, longitude: 0.0);
        final lat60Proj = LocalMarsProjection(lat60Origin);
        final lat60East = lat60Proj.project(
          GeoCoordinate(latitude: 60.0, longitude: 1.0),
        );
        expect(lat60East.x, closeTo(0.5 * oneDegreeArcKm, 1e-9));
        expect(lat60East.y, closeTo(0.0, 1e-12));
      },
    );

    test('projects shortest signed longitude delta across antimeridian', () {
      // cos(10 deg) * 59.1579349963478 = 58.25919283 km
      const expected1DegAt10LatKm = 58.25919283;

      final projEast = LocalMarsProjection(
        GeoCoordinate(latitude: 10.0, longitude: 179.5),
      );
      final wrappedEast = projEast.project(
        GeoCoordinate(latitude: 10.0, longitude: -179.5),
      );
      expect(wrappedEast.x, closeTo(expected1DegAt10LatKm, 1e-6));
      expect(wrappedEast.y, closeTo(0.0, 1e-12));

      final projWest = LocalMarsProjection(
        GeoCoordinate(latitude: 10.0, longitude: -179.5),
      );
      final wrappedWest = projWest.project(
        GeoCoordinate(latitude: 10.0, longitude: 179.5),
      );
      expect(wrappedWest.x, closeTo(-expected1DegAt10LatKm, 1e-6));
      expect(wrappedWest.y, closeTo(0.0, 1e-12));
    });

    test('round-trips project and unproject within 1e-6 degrees', () {
      final cases = <(GeoCoordinate, List<GeoCoordinate>)>[
        (
          GeoCoordinate(latitude: 18.4, longitude: 77.5),
          [
            GeoCoordinate(latitude: 18.38, longitude: 77.45),
            GeoCoordinate(latitude: 18.55, longitude: 77.72),
          ],
        ),
        (
          GeoCoordinate(latitude: -4.7, longitude: -137.4),
          [
            GeoCoordinate(latitude: -4.58, longitude: -137.39),
            GeoCoordinate(latitude: -4.85, longitude: -137.55),
          ],
        ),
        (
          GeoCoordinate(latitude: 5.0, longitude: 179.8),
          [
            GeoCoordinate(latitude: 5.1, longitude: -179.7),
            GeoCoordinate(latitude: 4.9, longitude: -180.0),
          ],
        ),
        (
          GeoCoordinate(latitude: 5.0, longitude: -179.8),
          [GeoCoordinate(latitude: 5.05, longitude: 179.9)],
        ),
      ];

      for (final (origin, targets) in cases) {
        final projection = LocalMarsProjection(origin);
        for (final target in targets) {
          final xy = projection.project(target);
          final roundTrip = projection.unproject(xy.x, xy.y);

          expect(
            (roundTrip.latitude - target.latitude).abs(),
            lessThanOrEqualTo(1e-6),
          );
          expect(
            _shortestLongitudeDeltaDeg(roundTrip.longitude, target.longitude),
            lessThanOrEqualTo(1e-6),
          );
        }
      }
    });

    test(
      'unproject rejects non-finite coordinates and out-of-range latitude',
      () {
        final projection = LocalMarsProjection(
          GeoCoordinate(latitude: 0.0, longitude: 0.0),
        );

        expect(
          () => projection.unproject(double.nan, 0.0),
          throwsArgumentError,
        );
        expect(
          () => projection.unproject(0.0, double.infinity),
          throwsArgumentError,
        );
        expect(
          () => projection.unproject(double.negativeInfinity, 0.0),
          throwsArgumentError,
        );
        expect(() => projection.unproject(0.0, 6000.0), throwsArgumentError);
        expect(() => projection.unproject(0.0, -6000.0), throwsArgumentError);
      },
    );
  });
}
