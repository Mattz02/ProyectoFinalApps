import 'geo_coordinate.dart';
import 'rover.dart';

/// Maximum expedition name length, counted in Unicode code points after
/// trimming surrounding whitespace.
const int expeditionNameMaxLength = 80;

/// Minimum number of points a saved expedition must contain.
const int expeditionMinPoints = 2;

/// Maximum number of points an expedition may contain (documented bound).
const int expeditionMaxPoints = 200;

/// Maximum optional point label length, in code points after trimming.
const int expeditionPointLabelMaxLength = 80;

/// Maximum length of a referenced historical waypoint ID, in code points.
const int expeditionSourceWaypointIdMaxLength = 64;

/// A hypothetical, user-created route point. It is not a measured
/// observation: it carries no elevation or terrain information.
final class ExpeditionPoint {
  const ExpeditionPoint({
    this.id,
    required this.coordinate,
    this.label,
    this.sourceWaypointId,
  });

  /// Stable storage identity; `null` until the point has been persisted.
  final int? id;
  final GeoCoordinate coordinate;

  /// Optional user-facing label.
  final String? label;

  /// Source ID of the historical rover waypoint the point was snapped to,
  /// if any. The point remains hypothetical even when snapped.
  final String? sourceWaypointId;
}

/// Unsaved or edited expedition content. Order of [points] is the route order.
final class ExpeditionDraft {
  ExpeditionDraft({
    this.id,
    required this.name,
    required this.rover,
    required List<ExpeditionPoint> points,
  }) : points = List.unmodifiable(points);

  /// Identity of the persisted expedition being edited; `null` when new.
  final int? id;
  final String name;
  final RoverId rover;
  final List<ExpeditionPoint> points;

  /// Canonical values for storage. Validate the original draft first so
  /// normalization cannot hide an invalid name or point label.
  ExpeditionDraft normalizedForSave() => ExpeditionDraft(
    id: id,
    name: name.trim(),
    rover: rover,
    points: [
      for (final point in points)
        ExpeditionPoint(
          id: point.id,
          coordinate: point.coordinate,
          label: point.label?.trim(),
          sourceWaypointId: point.sourceWaypointId,
        ),
    ],
  );
}

/// A persisted expedition with stable identity and UTC timestamps.
final class Expedition {
  Expedition({
    required this.id,
    required this.name,
    required this.rover,
    required List<ExpeditionPoint> points,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  }) : points = List.unmodifiable(points) {
    if (!createdAtUtc.isUtc || !updatedAtUtc.isUtc) {
      throw ArgumentError('Expedition timestamps must be UTC.');
    }
  }

  final int id;
  final String name;
  final RoverId rover;
  final List<ExpeditionPoint> points;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  List<GeoCoordinate> get coordinates =>
      List.unmodifiable(points.map((point) => point.coordinate));

  ExpeditionDraft toDraft() =>
      ExpeditionDraft(id: id, name: name, rover: rover, points: points);
}
