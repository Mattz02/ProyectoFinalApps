import '../../domain/entities/expedition.dart';
import '../../domain/entities/geo_coordinate.dart';
import '../../domain/entities/rover.dart';

/// SQLite row representation of an expedition header plus its ordered
/// points. Raw rows never leave the data layer.
final class ExpeditionRecord {
  const ExpeditionRecord({
    this.id,
    required this.name,
    required this.regionId,
    required this.createdAtUtcMs,
    required this.updatedAtUtcMs,
    required this.points,
  });

  factory ExpeditionRecord.fromDraft(
    ExpeditionDraft draft, {
    required int nowUtcMs,
  }) => ExpeditionRecord(
    id: draft.id,
    name: draft.name,
    regionId: regionIdOf(draft.rover),
    createdAtUtcMs: nowUtcMs,
    updatedAtUtcMs: nowUtcMs,
    points: [
      for (final point in draft.points)
        ExpeditionPointRecord(
          id: point.id,
          latitude: point.coordinate.latitude,
          longitude: point.coordinate.longitude,
          label: point.label,
          sourceWaypointId: point.sourceWaypointId,
        ),
    ],
  );

  factory ExpeditionRecord.fromRow(
    Map<String, Object?> row,
    List<ExpeditionPointRecord> points,
  ) => ExpeditionRecord(
    id: row['id']! as int,
    name: row['name']! as String,
    regionId: row['region_id']! as String,
    createdAtUtcMs: row['created_at_utc']! as int,
    updatedAtUtcMs: row['updated_at_utc']! as int,
    points: points,
  );

  final int? id;
  final String name;
  final String regionId;
  final int createdAtUtcMs;
  final int updatedAtUtcMs;

  /// Ordered by position; the list index is the stored `position`.
  final List<ExpeditionPointRecord> points;

  Map<String, Object?> headerRow() => {
    'name': name,
    'region_id': regionId,
    'created_at_utc': createdAtUtcMs,
    'updated_at_utc': updatedAtUtcMs,
  };

  /// Maps to the domain entity. Throws [FormatException] or [ArgumentError]
  /// for corrupt rows (unknown region, invalid coordinates, missing id).
  Expedition toEntity() {
    final id = this.id;
    if (id == null) throw const FormatException('Stored row has no id.');
    return Expedition(
      id: id,
      name: name,
      rover: roverOf(regionId),
      points: [for (final point in points) point.toEntity()],
      createdAtUtc: DateTime.fromMillisecondsSinceEpoch(
        createdAtUtcMs,
        isUtc: true,
      ),
      updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
        updatedAtUtcMs,
        isUtc: true,
      ),
    );
  }

  static String regionIdOf(RoverId rover) => switch (rover) {
    RoverId.perseverance => 'perseverance',
    RoverId.curiosity => 'curiosity',
  };

  static RoverId roverOf(String regionId) => switch (regionId) {
    'perseverance' => RoverId.perseverance,
    'curiosity' => RoverId.curiosity,
    _ => throw FormatException('Unsupported region id', regionId),
  };
}

final class ExpeditionPointRecord {
  const ExpeditionPointRecord({
    this.id,
    required this.latitude,
    required this.longitude,
    this.label,
    this.sourceWaypointId,
  });

  factory ExpeditionPointRecord.fromRow(Map<String, Object?> row) =>
      ExpeditionPointRecord(
        id: row['id']! as int,
        latitude: (row['latitude']! as num).toDouble(),
        longitude: (row['longitude']! as num).toDouble(),
        label: row['label'] as String?,
        sourceWaypointId: row['source_waypoint_id'] as String?,
      );

  final int? id;
  final double latitude;
  final double longitude;
  final String? label;
  final String? sourceWaypointId;

  Map<String, Object?> row({
    required int expeditionId,
    required int position,
    bool includeId = false,
  }) => {
    if (includeId) 'id': id,
    'expedition_id': expeditionId,
    'position': position,
    'latitude': latitude,
    'longitude': longitude,
    'label': label,
    'source_waypoint_id': sourceWaypointId,
  };

  ExpeditionPoint toEntity() => ExpeditionPoint(
    id: id,
    coordinate: GeoCoordinate(latitude: latitude, longitude: longitude),
    label: label,
    sourceWaypointId: sourceWaypointId,
  );
}
