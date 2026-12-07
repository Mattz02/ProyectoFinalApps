import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/planning_region.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/entities/rover_region.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/usecases/calculate_route_distance.dart';
import 'package:explorador_marte/domain/usecases/validate_expedition.dart';
import 'package:flutter_test/flutter_test.dart';

// Independent oracles (never derived from production code), R = 3389.5 km:
// 1 degree of great-circle arc = R * pi / 180 = 59.1579349963478 km.
// Equator and any meridian are great circles, so arcs there are exact
// multiples of that constant. Tolerance: relative 1e-9.
const _degKm = 59.1579349963478;

GeoCoordinate _c(double lat, double lon) =>
    GeoCoordinate(latitude: lat, longitude: lon);

Matcher _near(double expected) =>
    closeTo(expected, (expected.abs() * 1e-9) + 1e-12);

ExpeditionPoint _p(double lat, double lon) =>
    ExpeditionPoint(coordinate: _c(lat, lon));

// Synthetic region box: lat 18..19, lon 77..78.
PlanningRegion _region({RoverId rover = RoverId.perseverance}) =>
    PlanningRegion(
      rover: rover,
      bounds: GeoBounds(south: 18, north: 19, west: 77, east: 78),
    );

List<ExpeditionPoint> _validPoints(int n) => [
  for (var i = 0; i < n; i++) _p(18.5, 77.1 + i * 0.001),
];

ExpeditionDraft _draft({
  String name = 'Ruta',
  RoverId rover = RoverId.perseverance,
  List<ExpeditionPoint>? points,
}) => ExpeditionDraft(
  name: name,
  rover: rover,
  points: points ?? _validPoints(2),
);

void main() {
  const calc = CalculateRouteDistance();

  group('CalculateRouteDistance', () {
    test('Given no points, then no legs and total 0', () {
      final m = calc(const []);
      expect(m.legsKm, isEmpty);
      expect(m.totalKm, 0);
    });

    test('Given one point, then no legs and total 0', () {
      final m = calc([_c(10, 20)]);
      expect(m.legsKm, isEmpty);
      expect(m.totalKm, 0);
    });

    test('Given two equatorial points 1 degree apart, then one leg', () {
      final m = calc([_c(0, 10), _c(0, 11)]);
      expect(m.legsKm, hasLength(1));
      expect(m.legsKm.single, _near(_degKm));
      expect(m.totalKm, _near(_degKm));
    });

    test('Given a multi-leg meridian route, total is the sum of legs', () {
      // Longitude 40: 0 -> 10 -> -5 deg = 10 deg and 15 deg of arc.
      final m = calc([_c(0, 40), _c(10, 40), _c(-5, 40)]);
      expect(m.legsKm, hasLength(2));
      expect(m.legsKm[0], _near(10 * _degKm));
      expect(m.legsKm[1], _near(15 * _degKm));
      expect(m.totalKm, _near(25 * _degKm));
      expect(m.totalKm, _near(m.legsKm.reduce((a, b) => a + b)));
    });

    test('Given a reversed route (AC06), total is preserved', () {
      final route = [_c(0, 40), _c(10, 40), _c(-5, 40)];
      final forward = calc(route);
      final backward = calc(route.reversed.toList());
      expect(backward.totalKm, _near(25 * _degKm));
      expect(backward.totalKm, _near(forward.totalKm));
      expect(backward.legsKm[0], _near(15 * _degKm));
      expect(backward.legsKm[1], _near(10 * _degKm));
    });

    test('Given a reordered route, leg i joins points i and i+1', () {
      // Meridian 0: A=0, B=10, C=30 deg. Order C, A, B -> 30 deg, 10 deg.
      final m = calc([_c(30, 0), _c(0, 0), _c(10, 0)]);
      expect(m.legsKm[0], _near(30 * _degKm));
      expect(m.legsKm[1], _near(10 * _degKm));
      expect(m.totalKm, _near(40 * _degKm));
    });

    test('Given a leg across the antimeridian, then the short arc is used', () {
      // 179.9 E -> -179.9 E at the equator = 0.2 deg of arc.
      final m = calc([_c(0, 179.9), _c(0, -179.9)]);
      expect(m.legsKm.single, _near(0.2 * _degKm));
    });

    test('Given repeated identical points, then the leg is zero', () {
      final m = calc([_c(5, 5), _c(5, 5)]);
      expect(m.legsKm.single, 0);
      expect(m.totalKm, 0);
    });
  });

  group('GeoBounds', () {
    test('contains inside, edges and rejects outside', () {
      final b = GeoBounds(south: 10, north: 20, west: 30, east: 40);
      expect(b.contains(_c(15, 35)), isTrue);
      expect(b.contains(_c(10, 30)), isTrue);
      expect(b.contains(_c(20, 40)), isTrue);
      expect(b.contains(_c(9.999, 35)), isFalse);
      expect(b.contains(_c(20.001, 35)), isFalse);
      expect(b.contains(_c(15, 29.999)), isFalse);
      expect(b.contains(_c(15, 40.001)), isFalse);
    });

    test('Given west > east, the box crosses the antimeridian', () {
      final b = GeoBounds(south: -5, north: 5, west: 170, east: -170);
      expect(b.contains(_c(0, 175)), isTrue);
      expect(b.contains(_c(0, 180 - 1e-9)), isTrue);
      expect(b.contains(_c(0, -180)), isTrue);
      expect(b.contains(_c(0, -175)), isTrue);
      expect(b.contains(_c(0, 0)), isFalse);
      expect(b.contains(_c(0, 169)), isFalse);
      expect(b.contains(_c(0, -169)), isFalse);
    });

    test('constructor rejects non-finite and out-of-range values', () {
      GeoBounds make({
        double s = 0,
        double n = 1,
        double w = 0,
        double e = 1,
      }) => GeoBounds(south: s, north: n, west: w, east: e);
      expect(() => make(s: double.nan), throwsArgumentError);
      expect(() => make(n: double.infinity), throwsArgumentError);
      expect(() => make(w: double.nan), throwsArgumentError);
      expect(() => make(e: double.negativeInfinity), throwsArgumentError);
      expect(() => make(s: -91), throwsArgumentError);
      expect(() => make(n: 91), throwsArgumentError);
      expect(() => make(w: -181), throwsArgumentError);
      expect(() => make(e: 181), throwsArgumentError);
    });

    test('constructor rejects south > north', () {
      expect(
        () => GeoBounds(south: 5, north: 4, west: 0, east: 1),
        throwsArgumentError,
      );
    });

    test('enclosing without margin encloses every input', () {
      final pts = [_c(10, 20), _c(-3, 25), _c(7, 22)];
      final b = GeoBounds.enclosing(pts);
      for (final p in pts) {
        expect(b.contains(p), isTrue);
      }
      expect(b.south, closeTo(-3, 1e-9));
      expect(b.north, closeTo(10, 1e-9));
      expect(b.west, closeTo(20, 1e-9));
      expect(b.east, closeTo(25, 1e-9));
    });

    test('margin expands latitude by marginKm / (R*pi/180) degrees', () {
      // Oracle: 10 km / 59.1579349963478 km-per-degree.
      const marginDeg = 10 / _degKm;
      final b = GeoBounds.enclosing([_c(0, 30), _c(5, 31)], marginKm: 10);
      expect(b.south, closeTo(0 - marginDeg, 1e-9));
      expect(b.north, closeTo(5 + marginDeg, 1e-9));
      // Longitude degrees shrink with cos(lat), so it grows at least as much.
      expect(b.west, lessThanOrEqualTo(30 - marginDeg + 1e-9));
      expect(b.east, greaterThanOrEqualTo(31 + marginDeg - 1e-9));
    });

    test('Given points across the antimeridian, box wraps and excludes 0', () {
      final b = GeoBounds.enclosing([_c(0, 179.9), _c(0, -179.9)]);
      expect(b.contains(_c(0, 179.9)), isTrue);
      expect(b.contains(_c(0, -179.9)), isTrue);
      expect(b.contains(_c(0, -180)), isTrue);
      expect(b.contains(_c(0, 0)), isFalse);
    });

    test('enclosing an empty iterable throws ArgumentError', () {
      expect(() => GeoBounds.enclosing(const []), throwsArgumentError);
    });
  });

  group('PlanningRegion.fromSnapshot (synthetic fixture)', () {
    // Synthetic data, not NASA data: lat 18.40..18.44, lon 77.40..77.46.
    RoverRegion fixture() => RoverRegion(
      rover: RoverId.perseverance,
      traverses: [
        [_c(18.40, 77.40), _c(18.42, 77.43), _c(18.44, 77.46)],
        [_c(18.41, 77.41), _c(18.43, 77.45)],
      ],
      waypoints: [
        RoverWaypoint(id: 'w1', coordinate: _c(18.405, 77.405)),
        RoverWaypoint(id: 'w2', coordinate: _c(18.435, 77.455)),
      ],
      sources: const [],
    );

    test('contains every traverse vertex and waypoint; keeps rover', () {
      final region = PlanningRegion.fromSnapshot(fixture());
      expect(region.rover, RoverId.perseverance);
      for (final t in fixture().traverses) {
        for (final v in t) {
          expect(region.contains(v), isTrue);
        }
      }
      for (final w in fixture().waypoints) {
        expect(region.contains(w.coordinate), isTrue);
      }
    });

    test('1 km beyond the data is inside the 2 km margin, 5 km is not', () {
      final region = PlanningRegion.fromSnapshot(fixture());
      const maxLat = 18.44;
      expect(region.contains(_c(maxLat + 1 / _degKm, 77.45)), isTrue);
      expect(region.contains(_c(maxLat + 5 / _degKm, 77.45)), isFalse);
      const minLat = 18.40;
      expect(region.contains(_c(minLat - 1 / _degKm, 77.41)), isTrue);
      expect(region.contains(_c(minLat - 5 / _degKm, 77.41)), isFalse);
      // East/west: 1 degree of longitude here is shorter than _degKm, so
      // 0.0169 deg is under 1 km and 0.09 deg is over 5 km.
      expect(region.contains(_c(18.42, 77.46 + 0.0169)), isTrue);
      expect(region.contains(_c(18.42, 77.46 + 0.09)), isFalse);
      expect(region.contains(_c(18.42, 77.40 - 0.0169)), isTrue);
      expect(region.contains(_c(18.42, 77.40 - 0.09)), isFalse);
    });
  });

  group('ValidateExpedition (AC07)', () {
    const validate = ValidateExpedition();
    List<ExpeditionIssueKind> kinds(ExpeditionDraft d, [PlanningRegion? r]) =>
        validate(d, r ?? _region()).map((i) => i.kind).toList();

    test('a valid draft has no issues', () {
      expect(validate(_draft(), _region()), isEmpty);
    });

    test('blank or whitespace-only names are nameEmpty', () {
      expect(kinds(_draft(name: '')), [ExpeditionIssueKind.nameEmpty]);
      expect(kinds(_draft(name: '   ')), [ExpeditionIssueKind.nameEmpty]);
    });

    test('names are trimmed before length checks', () {
      expect(validate(_draft(name: '  name  '), _region()), isEmpty);
      expect(validate(_draft(name: ' ${'a' * 80} '), _region()), isEmpty);
    });

    test('80 code points pass, 81 are nameTooLong', () {
      expect(validate(_draft(name: 'a' * 80), _region()), isEmpty);
      // Emoji are 1 code point but 2 UTF-16 units: 80 of them must pass.
      expect(validate(_draft(name: '😀' * 80), _region()), isEmpty);
      expect(kinds(_draft(name: 'a' * 81)), [ExpeditionIssueKind.nameTooLong]);
      expect(kinds(_draft(name: '😀' * 81)), [ExpeditionIssueKind.nameTooLong]);
    });

    test('control characters in the name are rejected', () {
      expect(kinds(_draft(name: 'a\nb')), [
        ExpeditionIssueKind.nameHasControlCharacters,
      ]);
      expect(kinds(_draft(name: 'a\tb')), [
        ExpeditionIssueKind.nameHasControlCharacters,
      ]);
    });

    test('point counts: 1 and 201 fail; 2 and 200 pass', () {
      expect(kinds(_draft(points: _validPoints(1))), [
        ExpeditionIssueKind.tooFewPoints,
      ]);
      expect(kinds(_draft(points: const [])), [
        ExpeditionIssueKind.tooFewPoints,
      ]);
      expect(validate(_draft(points: _validPoints(2)), _region()), isEmpty);
      expect(validate(_draft(points: _validPoints(200)), _region()), isEmpty);
      expect(kinds(_draft(points: _validPoints(201))), [
        ExpeditionIssueKind.tooManyPoints,
      ]);
    });

    test('a point outside the region reports its zero-based index', () {
      final pts = [..._validPoints(3), _p(50, 10), _p(18.5, 77.5)];
      final issues = validate(_draft(points: pts), _region());
      expect(issues, [
        const ExpeditionIssue(
          ExpeditionIssueKind.pointOutsideRegion,
          pointIndex: 3,
        ),
      ]);
    });

    test('a region of another rover is regionMismatch', () {
      final issues = kinds(
        _draft(rover: RoverId.perseverance),
        _region(rover: RoverId.curiosity),
      );
      expect(issues, [ExpeditionIssueKind.regionMismatch]);
    });

    test('multiple problems are reported together', () {
      final draft = _draft(name: ' ', points: [_p(50, 10)]);
      final issues = validate(draft, _region());
      expect(
        issues,
        unorderedEquals(const [
          ExpeditionIssue(ExpeditionIssueKind.nameEmpty),
          ExpeditionIssue(ExpeditionIssueKind.tooFewPoints),
          ExpeditionIssue(
            ExpeditionIssueKind.pointOutsideRegion,
            pointIndex: 0,
          ),
        ]),
      );
    });
  });
}
