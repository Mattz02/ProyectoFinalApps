import 'geo_coordinate.dart';
import 'rover.dart';

final class RoverWaypoint {
  const RoverWaypoint({
    required this.id,
    required this.coordinate,
    this.sol,
    this.elevationMeters,
    this.cumulativeDistanceMeters,
  });

  final String id;
  final GeoCoordinate coordinate;
  final int? sol;
  final double? elevationMeters;
  final double? cumulativeDistanceMeters;
}

final class RoverRegion {
  RoverRegion({
    required this.rover,
    required List<List<GeoCoordinate>> traverses,
    required List<RoverWaypoint> waypoints,
    required List<DataProvenance> sources,
  }) : traverses = List.unmodifiable(
         traverses.map(List<GeoCoordinate>.unmodifiable),
       ),
       waypoints = List.unmodifiable(waypoints),
       sources = List.unmodifiable(sources);

  final RoverId rover;

  /// Ordered polylines. Separate entries do not imply a connection.
  final List<List<GeoCoordinate>> traverses;
  final List<RoverWaypoint> waypoints;
  final List<DataProvenance> sources;
}

final class DataProvenance {
  const DataProvenance({
    required this.label,
    required this.sourceUrl,
    required this.credit,
    required this.snapshotLabel,
    required this.coordinateReference,
  });

  final String label;
  final String sourceUrl;
  final String credit;
  final String snapshotLabel;
  final String coordinateReference;
}
