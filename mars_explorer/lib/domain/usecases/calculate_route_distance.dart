import '../entities/geo_coordinate.dart';
import '../services/geometry/mars_geometry.dart';

/// Modeled spherical distances of an ordered route. Values are kilometers at
/// full double precision; they are not odometry or traversability estimates.
final class RouteMeasurement {
  RouteMeasurement({required List<double> legsKm, required this.totalKm})
    : legsKm = List.unmodifiable(legsKm);

  /// `legsKm[i]` is the leg from point `i` to point `i + 1`.
  final List<double> legsKm;
  final double totalKm;
}

/// Measures each leg with the project's Haversine model (mean Mars radius
/// 3389.5 km) and the route total as the sum of its legs.
final class CalculateRouteDistance {
  const CalculateRouteDistance();

  RouteMeasurement call(List<GeoCoordinate> points) {
    final legs = <double>[
      for (var i = 0; i + 1 < points.length; i++)
        marsDistanceKm(points[i], points[i + 1]),
    ];
    var total = 0.0;
    for (final leg in legs) {
      total += leg;
    }
    return RouteMeasurement(legsKm: legs, totalKm: total);
  }
}
