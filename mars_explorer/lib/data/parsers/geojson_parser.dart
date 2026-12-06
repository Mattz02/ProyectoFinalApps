import 'dart:convert';

import '../../domain/entities/geo_coordinate.dart';
import '../../domain/entities/rover_region.dart';

typedef _Feature = ({
  Map<String, Object?> geometry,
  Map<String, Object?>? properties,
});

/// Parses a layer already verified to use Mars planetocentric latitude and
/// east-positive longitude, in degrees. Byte limits, source verification and
/// unit/key mapping belong to the caller; a JSON `crs` member is not evidence.
///
/// A malformed feature rejects the whole layer. No partial data are returned.
final class GeoJsonParser {
  const GeoJsonParser();

  static const _maxFeatures = 20000;
  static const _maxPositions = 500000;

  /// Returns each source line as a separate polyline, in source order.
  List<List<GeoCoordinate>> parseTraverse(String source) {
    final lines = <List<GeoCoordinate>>[];
    var positionCount = 0;

    void addLine(Object? coordinates) {
      if (coordinates is! List<Object?> || coordinates.length < 2) {
        throw const FormatException('LineString needs at least two positions.');
      }
      positionCount += coordinates.length;
      if (positionCount > _maxPositions) {
        throw const FormatException('Layer has too many positions.');
      }
      lines.add(List<GeoCoordinate>.unmodifiable(coordinates.map(_position)));
    }

    for (final feature in _features(source)) {
      final coordinates = feature.geometry['coordinates'];
      switch (feature.geometry['type']) {
        case 'LineString':
          addLine(coordinates);
        case 'MultiLineString':
          if (coordinates is! List<Object?> || coordinates.isEmpty) {
            throw const FormatException(
              'MultiLineString needs at least one line.',
            );
          }
          for (final line in coordinates) {
            addLine(line);
          }
        default:
          throw const FormatException('Traverse geometry must be a line.');
      }
    }
    return List.unmodifiable(lines);
  }

  /// Optional property keys must refer to verified source values (meters for
  /// elevation and cumulative distance). Absent and null values stay null.
  List<RoverWaypoint> parseWaypoints(
    String source, {
    required String idKey,
    String? solKey,
    String? elevationKey,
    String? distanceKey,
  }) {
    final waypoints = <RoverWaypoint>[];
    final ids = <String>{};
    for (final feature in _features(source)) {
      if (feature.geometry['type'] != 'Point') {
        throw const FormatException('Waypoint geometry must be a Point.');
      }
      // One position per feature, so the feature cap also caps positions here.
      final properties = feature.properties;
      final id = _sourceId(properties?[idKey]);
      if (!ids.add(id)) {
        throw const FormatException('Duplicate waypoint ID.');
      }
      final elevation = _optionalNumber(properties, elevationKey);
      final distance = _optionalNumber(properties, distanceKey);
      if (distance != null && distance < 0) {
        throw const FormatException('Cumulative distance cannot be negative.');
      }
      waypoints.add(
        RoverWaypoint(
          id: id,
          coordinate: _position(feature.geometry['coordinates']),
          sol: _optionalSol(solKey == null ? null : properties?[solKey]),
          elevationMeters: elevation,
          cumulativeDistanceMeters: distance,
        ),
      );
    }
    return List.unmodifiable(waypoints);
  }

  Iterable<_Feature> _features(String source) sync* {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const FormatException('Invalid JSON in rover layer.');
    }
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Rover layer must be an object.');
    }
    final List<Object?> features;
    switch (decoded['type']) {
      case 'Feature':
        features = [decoded];
      case 'FeatureCollection':
        final items = decoded['features'];
        if (items is! List<Object?>) {
          throw const FormatException(
            'FeatureCollection needs a features array.',
          );
        }
        features = items;
      default:
        throw const FormatException('Expected a Feature or FeatureCollection.');
    }
    if (features.length > _maxFeatures) {
      throw const FormatException('Layer has too many features.');
    }
    for (final item in features) {
      if (item is! Map<String, Object?> || item['type'] != 'Feature') {
        throw const FormatException('Layer contains an invalid Feature.');
      }
      final geometry = item['geometry'];
      if (geometry is! Map<String, Object?>) {
        throw const FormatException('Feature needs a geometry object.');
      }
      final properties = switch (item['properties']) {
        null => null,
        Map<String, Object?> map => map,
        _ => throw const FormatException(
          'Feature properties must be an object or null.',
        ),
      };
      yield (geometry: geometry, properties: properties);
    }
  }

  static GeoCoordinate _position(Object? value) {
    if (value is! List<Object?> || value.length < 2 || value.length > 3) {
      throw const FormatException(
        'Position must be [lon, lat] or [lon, lat, z].',
      );
    }
    final longitude = _finiteNumber(value[0], 'longitude');
    final latitude = _finiteNumber(value[1], 'latitude');
    if (longitude < -180 ||
        longitude >= 180 ||
        latitude < -90 ||
        latitude > 90) {
      throw const FormatException(
        'Position is outside the canonical Mars range.',
      );
    }
    if (value.length == 3) {
      // A valid z is not a substitute for the mapped waypoint elevation field.
      _finiteNumber(value[2], 'third ordinate');
    }
    return GeoCoordinate(latitude: latitude, longitude: longitude);
  }

  static String _sourceId(Object? value) {
    if (value is int) return value.toString();
    if (value is String && value.trim().isNotEmpty) return value;
    throw const FormatException(
      'Waypoint ID must be an integer or nonblank string.',
    );
  }

  static int? _optionalSol(Object? value) {
    if (value == null) return null;
    if (value is! int || value < 0) {
      throw const FormatException(
        'Waypoint sol must be a nonnegative integer.',
      );
    }
    return value;
  }

  static double? _optionalNumber(
    Map<String, Object?>? properties,
    String? key,
  ) {
    if (key == null) return null;
    final value = properties?[key];
    return value == null ? null : _finiteNumber(value, key);
  }

  static double _finiteNumber(Object? value, String field) {
    if (value is! num || !value.isFinite) {
      throw FormatException('Expected a finite number for $field.');
    }
    return value.toDouble();
  }
}
