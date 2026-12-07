import 'dart:math' as math;

import '../services/geometry/mars_geometry.dart';
import 'geo_coordinate.dart';
import 'rover.dart';
import 'rover_region.dart';

/// Margin added around the verified snapshot extent, in kilometers, so a
/// route may start or end slightly beyond the historical traverse. It is a
/// planning convenience, not a terrain, safety or mission boundary.
const double planningRegionMarginKm = 2.0;

/// Latitude/longitude box in canonical Mars coordinates (degrees,
/// planetocentric latitude, east-positive longitude in [-180, 180)).
///
/// Edges are inclusive. When [west] > [east] the box crosses the
/// antimeridian; `west == -180, east == 180` covers every longitude.
final class GeoBounds {
  GeoBounds({
    required this.south,
    required this.north,
    required this.west,
    required this.east,
  }) {
    for (final (name, value) in [('south', south), ('north', north)]) {
      if (!value.isFinite || value < -90 || value > 90) {
        throw ArgumentError.value(value, name, 'Must be in [-90, 90].');
      }
    }
    if (south > north) {
      throw ArgumentError.value(south, 'south', 'Must not exceed north.');
    }
    for (final (name, value) in [('west', west), ('east', east)]) {
      if (!value.isFinite || value < -180 || value > 180) {
        throw ArgumentError.value(value, name, 'Must be in [-180, 180].');
      }
    }
  }

  /// Angular box enclosing a local cluster, padded using [marginKm]
  /// and the project's spherical Mars model.
  ///
  /// Longitudes are measured as shortest signed offsets from the first point,
  /// so a cluster straddling the antimeridian yields a wrapped box.
  /// The latitude padding uses a meridian arc; the longitude padding uses
  /// a parallel arc at the largest absolute padded latitude. This box is
  /// not a geodesic buffer or an official or safety boundary.
  factory GeoBounds.enclosing(
    Iterable<GeoCoordinate> points, {
    double marginKm = 0,
  }) {
    if (!marginKm.isFinite || marginKm < 0) {
      throw ArgumentError.value(marginKm, 'marginKm', 'Must be finite, >= 0.');
    }
    final iterator = points.iterator;
    if (!iterator.moveNext()) {
      throw ArgumentError.value(points, 'points', 'Must not be empty.');
    }
    final reference = iterator.current;
    var minLat = reference.latitude;
    var maxLat = reference.latitude;
    var minDelta = 0.0;
    var maxDelta = 0.0;
    do {
      final point = iterator.current;
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      final delta = _wrap(point.longitude - reference.longitude);
      minDelta = math.min(minDelta, delta);
      maxDelta = math.max(maxDelta, delta);
    } while (iterator.moveNext());

    final latMargin = marginKm / _kmPerDegree;
    final south = math.max(-90.0, minLat - latMargin);
    final north = math.min(90.0, maxLat + latMargin);
    final widestCos = math.cos(
      math.max(south.abs(), north.abs()) * math.pi / 180,
    );
    final lonMargin = marginKm == 0
        ? 0.0
        : (widestCos <= 1e-12 ? 360.0 : marginKm / (_kmPerDegree * widestCos));
    final span = (maxDelta - minDelta) + 2 * lonMargin;
    if (span >= 360) {
      return GeoBounds(south: south, north: north, west: -180, east: 180);
    }
    return GeoBounds(
      south: south,
      north: north,
      west: _wrap(reference.longitude + minDelta - lonMargin),
      east: _wrap(reference.longitude + maxDelta + lonMargin),
    );
  }

  final double south;
  final double north;
  final double west;
  final double east;

  bool contains(GeoCoordinate coordinate) {
    final latitude = coordinate.latitude;
    if (latitude < south || latitude > north) return false;
    final longitude = coordinate.longitude;
    return west <= east
        ? longitude >= west && longitude <= east
        : longitude >= west || longitude <= east;
  }

  static const double _kmPerDegree = marsMeanRadiusKm * math.pi / 180;

  /// Wraps to the canonical east-positive domain [-180, 180).
  static double _wrap(double degrees) {
    final wrapped = (degrees + 180) % 360 - 180;
    return wrapped == 180 ? -180 : wrapped;
  }
}

/// Region in which expeditions of a rover may be planned: the verified NASA
/// snapshot extent (traverses and waypoints) plus [planningRegionMarginKm].
final class PlanningRegion {
  const PlanningRegion({required this.rover, required this.bounds});

  factory PlanningRegion.fromSnapshot(
    RoverRegion region, {
    double marginKm = planningRegionMarginKm,
  }) {
    return PlanningRegion(
      rover: region.rover,
      bounds: GeoBounds.enclosing([
        for (final line in region.traverses) ...line,
        for (final waypoint in region.waypoints) waypoint.coordinate,
      ], marginKm: marginKm),
    );
  }

  final RoverId rover;
  final GeoBounds bounds;

  bool contains(GeoCoordinate coordinate) => bounds.contains(coordinate);
}
