import 'dart:math' as math;

import '../../entities/geo_coordinate.dart';

/// Mean volumetric radius from NASA's Mars Fact Sheet, in kilometers.
const double marsMeanRadiusKm = 3389.5;
const _radiansPerDegree = math.pi / 180;
const _kmPerDegree = marsMeanRadiusKm * _radiansPerDegree;

/// Modeled spherical great-circle distance in kilometers, not rover odometry
/// or a measure of traversability.
double marsDistanceKm(GeoCoordinate start, GeoCoordinate end) {
  final deltaLon = _wrapLongitude(end.longitude - start.longitude);
  final deltaLat = end.latitude - start.latitude;
  final cosProduct = _cosLatitude(start.latitude) * _cosLatitude(end.latitude);
  final a = (_haversine(deltaLat) + cosProduct * _haversine(deltaLon)).clamp(
    0.0,
    1.0,
  );
  // Near antipodes use the equivalent haversine to the antipode of end
  // instead of subtracting two nearly equal numbers (1 - a).
  final complement = a > 0.5
      ? _haversine(start.latitude + end.latitude) +
            cosProduct * _haversine(180.0 - deltaLon.abs())
      : 1 - a;
  final centralAngle = 2 * math.atan2(math.sqrt(a), math.sqrt(complement));
  return marsMeanRadiusKm * centralAngle;
}

/// Local equirectangular approximation: x is east and y is north, both in km.
/// Intended for small areas around [origin], not a raster CRS.
final class LocalMarsProjection {
  LocalMarsProjection(this.origin)
    : _eastKmPerDegree = _kmPerDegree * _cosLatitude(origin.latitude) {
    if (_eastKmPerDegree == 0) {
      throw ArgumentError.value(
        origin.latitude,
        'origin',
        'A pole is singular.',
      );
    }
  }

  final GeoCoordinate origin;
  final double _eastKmPerDegree;

  ({double x, double y}) project(GeoCoordinate point) => (
    x: _eastKmPerDegree * _wrapLongitude(point.longitude - origin.longitude),
    y: _kmPerDegree * (point.latitude - origin.latitude),
  );

  GeoCoordinate unproject(double x, double y) {
    if (!x.isFinite || !y.isFinite) {
      throw ArgumentError('Projected coordinates must be finite.');
    }
    final minY = _kmPerDegree * (-90 - origin.latitude);
    final maxY = _kmPerDegree * (90 - origin.latitude);
    if (y < minY || y > maxY) {
      throw ArgumentError.value(y, 'y', 'Projected latitude is out of range.');
    }
    // Reduce before division so even an extreme finite x cannot overflow.
    final deltaLon = x.remainder(360 * _eastKmPerDegree) / _eastKmPerDegree;
    final latitude = (origin.latitude + y / _kmPerDegree)
        .clamp(-90.0, 90.0)
        .toDouble();
    return GeoCoordinate(
      latitude: latitude,
      longitude: _wrapLongitude(origin.longitude + _wrapLongitude(deltaLon)),
    );
  }
}

double _haversine(double degrees) {
  final sine = math.sin(degrees * _radiansPerDegree / 2);
  return sine * sine;
}

double _cosLatitude(double degrees) =>
    degrees.abs() == 90 ? 0.0 : math.cos(degrees * _radiansPerDegree);

// The callers supply a difference/sum of canonical longitudes, or a delta
// already reduced to at most one revolution.
double _wrapLongitude(double degrees) {
  if (degrees >= 180) return degrees - 360;
  if (degrees < -180) return degrees + 360;
  return degrees;
}
