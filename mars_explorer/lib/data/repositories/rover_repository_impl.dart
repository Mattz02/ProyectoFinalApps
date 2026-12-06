import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/rover.dart';
import '../../domain/entities/rover_region.dart';
import '../../domain/errors/rover_failure.dart';
import '../../domain/repositories/rover_repository.dart';
import '../datasources/rover_asset_datasource.dart';
import '../parsers/geojson_parser.dart';

final class RoverRepositoryImpl implements RoverRepository {
  const RoverRepositoryImpl(this._source);

  final RoverAssetDataSource _source;
  static const _marsReference =
      'Marte · latitud planetocéntrica y longitud este (°)';

  @override
  Future<RoverRegion> load(RoverId rover) async {
    try {
      final manifest = _object(
        jsonDecode(await _source.readText('assets/manifest.json')),
      );
      if (manifest['schemaVersion'] != 1 ||
          manifest['coordinateReference'] != _marsReference ||
          manifest['longitudeConvention'] != 'east [-180,180)') {
        throw const FormatException(
          'Unsupported snapshot coordinate reference.',
        );
      }
      final entries = manifest['datasets'];
      if (entries is! List<Object?> || entries.length != 4) {
        throw const FormatException('Expected four snapshot entries.');
      }
      final layers = entries
          .map(_object)
          .where((e) => e['rover'] == rover.name);
      final traverse = _layer(layers, rover, 'traverse');
      final waypoints = _layer(layers, rover, 'waypoints');
      final raw = await Future.wait([
        _source.readBytes(
          _text(traverse, 'path'),
          expectedBytes: _count(traverse, 'bytes'),
        ),
        _source.readBytes(
          _text(waypoints, 'path'),
          expectedBytes: _count(waypoints, 'bytes'),
        ),
      ]);
      final coordinateReference = _text(manifest, 'coordinateReference');
      final credit = _text(manifest, 'credit');
      final sources = [
        for (final row in [traverse, waypoints])
          DataProvenance(
            label: _text(row, 'label'),
            sourceUrl: _text(row, 'url'),
            credit: credit,
            snapshotLabel: _text(row, 'snapshotLabel'),
            coordinateReference: coordinateReference,
          ),
      ];
      final fields = _object(waypoints['fields']);
      final expectedFields = <String, Object?>{
        'id': 'RMC',
        'sol': 'sol',
        'elevationMeters': 'elev_geoid',
        if (rover == RoverId.perseverance)
          'cumulativeDistanceMeters': 'dist_total_m',
      };
      if (!mapEquals(fields, expectedFields)) {
        throw const FormatException('Unsupported waypoint field mapping.');
      }
      return await compute(_parseSnapshot, (
        rover: rover,
        traverse: raw[0],
        waypoints: raw[1],
        traverseHash: _text(traverse, 'sha256'),
        waypointsHash: _text(waypoints, 'sha256'),
        segments: _count(traverse, 'segmentCount'),
        waypointCount: _count(waypoints, 'featureCount'),
        sources: sources,
        idKey: _text(fields, 'id'),
        solKey: _text(fields, 'sol'),
        elevationKey: _text(fields, 'elevationMeters'),
        distanceKey: fields.containsKey('cumulativeDistanceMeters')
            ? _text(fields, 'cumulativeDistanceMeters')
            : null,
      ), debugLabel: 'mmgis-${rover.name}');
    } on FormatException {
      throw const RoverFailure(
        kind: RoverFailureKind.invalidData,
        message: 'La instantánea no pasó la validación. Reintenta o reinstala la aplicación.',
      );
    } on FlutterError {
      throw const RoverFailure(
        kind: RoverFailureKind.missingAsset,
        message: 'Falta un archivo del mapa instalado. Reintenta o reinstala la aplicación.',
      );
    } on Exception {
      throw const RoverFailure(
        kind: RoverFailureKind.unavailable,
        message: 'No se pudo abrir el mapa local. Reintenta.',
      );
    }
  }
}

typedef _Snapshot = ({
  RoverId rover,
  Uint8List traverse,
  Uint8List waypoints,
  String traverseHash,
  String waypointsHash,
  int segments,
  int waypointCount,
  List<DataProvenance> sources,
  String idKey,
  String solKey,
  String elevationKey,
  String? distanceKey,
});

RoverRegion _parseSnapshot(_Snapshot snapshot) {
  if (sha256.convert(snapshot.traverse).toString() != snapshot.traverseHash ||
      sha256.convert(snapshot.waypoints).toString() != snapshot.waypointsHash) {
    throw const FormatException('Snapshot digest does not match the manifest.');
  }
  const parser = GeoJsonParser();
  final traverses = parser.parseTraverse(utf8.decode(snapshot.traverse));
  final waypoints = parser.parseWaypoints(
    utf8.decode(snapshot.waypoints),
    idKey: snapshot.idKey,
    solKey: snapshot.solKey,
    elevationKey: snapshot.elevationKey,
    distanceKey: snapshot.distanceKey,
  );
  if (traverses.length != snapshot.segments ||
      waypoints.length != snapshot.waypointCount) {
    throw const FormatException('Snapshot counts do not match the manifest.');
  }
  return RoverRegion(
    rover: snapshot.rover,
    traverses: traverses,
    waypoints: waypoints,
    sources: snapshot.sources,
  );
}

Map<String, Object?> _object(Object? value) {
  if (value is! Map<String, Object?>) {
    throw const FormatException('Expected an object in the snapshot manifest.');
  }
  return value;
}

Map<String, Object?> _layer(
  Iterable<Map<String, Object?>> rows,
  RoverId rover,
  String kind,
) {
  final candidates = rows.where((row) => row['kind'] == kind).toList();
  if (candidates.length != 1) {
    throw const FormatException('Missing or duplicate rover layer.');
  }
  final row = candidates.single;
  final code = rover == RoverId.perseverance ? 'M20' : 'MSL';
  final name = '${code}_$kind.json';
  if (row['path'] != 'assets/data/${rover.name}/$name' ||
      row['url'] !=
          'https://mars.nasa.gov/mmgis-maps/$code/Layers/json/$name') {
    throw const FormatException('Unrecognized snapshot source.');
  }
  return row;
}

String _text(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Missing manifest field: $key.');
}

int _count(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is int && value > 0) return value;
  throw FormatException('Invalid manifest count: $key.');
}
