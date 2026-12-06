import 'package:explorador_marte/data/parsers/geojson_parser.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/rover_region.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = GeoJsonParser();

  group('GeoJsonParser.parseTraverse', () {
    test('parses FeatureCollection LineString and MultiLineString without merging disjoint segments', () {
      const json = '''
        {
          "type": "FeatureCollection",
          "features": [
            {
              "type": "Feature",
              "properties": {"seg": "a"},
              "geometry": {
                "type": "LineString",
                "coordinates": [
                  [77.45, 18.38],
                  [77.46, 18.39, -2500.5]
                ]
              }
            },
            {
              "type": "Feature",
              "properties": null,
              "geometry": {
                "type": "MultiLineString",
                "coordinates": [
                  [
                    [-137.4, -4.6],
                    [-137.39, -4.59]
                  ],
                  [
                    [-180.0, -90.0, 0],
                    [179.999, 90.0, 12.25]
                  ]
                ]
              }
            }
          ]
        }
        ''';

      final traverses = parser.parseTraverse(json);

      expect(traverses, hasLength(3));
      expect(traverses[0], hasLength(2));
      expect(traverses[0][0].latitude, 18.38);
      expect(traverses[0][0].longitude, 77.45);
      expect(traverses[0][1].latitude, 18.39);
      expect(traverses[0][1].longitude, 77.46);

      expect(traverses[1], hasLength(2));
      expect(traverses[1][0].latitude, -4.6);
      expect(traverses[1][0].longitude, -137.4);

      expect(traverses[2], hasLength(2));
      expect(traverses[2][0].latitude, -90.0);
      expect(traverses[2][0].longitude, -180.0);
      expect(traverses[2][1].latitude, 90.0);
      expect(traverses[2][1].longitude, 179.999);
    });

    test('parses standalone Feature with LineString', () {
      const json = '''
      {
        "type": "Feature",
        "properties": {},
        "geometry": {
          "type": "LineString",
          "coordinates": [
            [10.25, -20.5],
            [10.5, -20.75]
          ]
        }
      }
      ''';

      final traverses = parser.parseTraverse(json);

      expect(traverses, hasLength(1));
      expect(traverses.single, hasLength(2));
      expect(traverses.single[0].latitude, -20.5);
      expect(traverses.single[0].longitude, 10.25);
      expect(traverses.single[1].latitude, -20.75);
      expect(traverses.single[1].longitude, 10.5);
    });

    test(
      'throws FormatException on wrong geometry or malformed coordinates',
      () {
        const invalidCases = <String>[
          '{"type":"Feature","properties":{},"geometry":{"type":"Point","coordinates":[77.4,18.3]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"Polygon","coordinates":[[[0,0],[1,0],[1,1],[0,0]]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"Unknown","coordinates":[[0,0],[1,1]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[77.4]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[180.0,0.0],[10.0,0.0]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[-180.1,0.0],[10.0,0.0]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[0.0,90.1],[0.0,0.0]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[0.0,-90.1],[0.0,0.0]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[1e309,0.0],[0.0,0.0]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[0.0,0.0,1e309],[1.0,1.0]]}}',
          '{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[0.0,0.0,null],[1.0,1.0]]}}',
        ];

        for (final json in invalidCases) {
          expect(
            () => parser.parseTraverse(json),
            throwsFormatException,
            reason: 'Expected FormatException for $json',
          );
        }
      },
    );

    test('throws FormatException on malformed root payload', () {
      const malformedPayloads = <String>[
        '',
        '{not valid json',
        '[]',
        '{"type":"Point","coordinates":[0,0]}',
        '{"type":"FeatureCollection","features":{}}',
        '{"type":"Feature","geometry":null}',
      ];

      for (final json in malformedPayloads) {
        expect(
          () => parser.parseTraverse(json),
          throwsFormatException,
          reason: 'Expected FormatException for $json',
        );
      }
    });
  });

  group('GeoJsonParser.parseWaypoints', () {
    test('parses Point FeatureCollection preserving zero vs absent/null optional fields', () {
      const json = '''
        {
          "type": "FeatureCollection",
          "features": [
            {
              "type": "Feature",
              "properties": {
                "wp_id": "wp-zero",
                "obs_sol": 0,
                "obs_elev_m": 0,
                "obs_dist_m": 0.0
              },
              "geometry": {
                "type": "Point",
                "coordinates": [77.45, 18.38, -2500.0]
              }
            },
            {
              "type": "Feature",
              "properties": {
                "wp_id": 42,
                "obs_sol": null,
                "obs_elev_m": null
              },
              "geometry": {
                "type": "Point",
                "coordinates": [-137.4, -4.6, 123.4]
              }
            }
          ]
        }
        ''';

      final waypoints = parser.parseWaypoints(
        json,
        idKey: 'wp_id',
        solKey: 'obs_sol',
        elevationKey: 'obs_elev_m',
        distanceKey: 'obs_dist_m',
      );

      expect(waypoints, hasLength(2));

      final first = waypoints[0];
      expect(first.id, 'wp-zero');
      expect(first.coordinate.latitude, 18.38);
      expect(first.coordinate.longitude, 77.45);
      expect(first.sol, 0);
      expect(first.elevationMeters, 0.0);
      expect(first.cumulativeDistanceMeters, 0.0);

      final second = waypoints[1];
      expect(second.id, '42');
      expect(second.coordinate.latitude, -4.6);
      expect(second.coordinate.longitude, -137.4);
      expect(second.sol, isNull);
      expect(second.elevationMeters, isNull);
      expect(second.cumulativeDistanceMeters, isNull);
    });

    test('parses standalone Point Feature with optional keys omitted and boundary coords', () {
      const json = '''
        {
          "type": "Feature",
          "properties": {
            "wp_id": 0
          },
          "geometry": {
            "type": "Point",
            "coordinates": [-180.0, 90.0]
          }
        }
        ''';

      final waypoints = parser.parseWaypoints(json, idKey: 'wp_id');

      expect(waypoints, hasLength(1));
      expect(waypoints.single.id, '0');
      expect(waypoints.single.coordinate, isA<GeoCoordinate>());
      expect(waypoints.single.coordinate.latitude, 90.0);
      expect(waypoints.single.coordinate.longitude, -180.0);
      expect(waypoints.single.sol, isNull);
      expect(waypoints.single.elevationMeters, isNull);
      expect(waypoints.single.cumulativeDistanceMeters, isNull);
      expect(waypoints.single, isA<RoverWaypoint>());
    });

    test(
      'throws FormatException on duplicate IDs including int/string collision',
      () {
        const duplicateString = '''
      {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"wp_id": "dup"},
            "geometry": {"type": "Point", "coordinates": [1.0, 2.0]}
          },
          {
            "type": "Feature",
            "properties": {"wp_id": "dup"},
            "geometry": {"type": "Point", "coordinates": [3.0, 4.0]}
          }
        ]
      }
      ''';
        const duplicateMixed = '''
      {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"wp_id": 7},
            "geometry": {"type": "Point", "coordinates": [1.0, 2.0]}
          },
          {
            "type": "Feature",
            "properties": {"wp_id": "7"},
            "geometry": {"type": "Point", "coordinates": [3.0, 4.0]}
          }
        ]
      }
      ''';

        expect(
          () => parser.parseWaypoints(duplicateString, idKey: 'wp_id'),
          throwsFormatException,
        );
        expect(
          () => parser.parseWaypoints(duplicateMixed, idKey: 'wp_id'),
          throwsFormatException,
        );
      },
    );

    test('throws FormatException on invalid IDs, wrong geometry, out-of-range coords, and bad optional numbers', () {
      const invalidCases = <String>[
        '{"type":"Feature","properties":null,"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":""},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":"   "},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":1.5},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":true},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":"a"},"geometry":{"type":"LineString","coordinates":[[0,0],[1,1]]}}',
        '{"type":"Feature","properties":{"wp_id":"a"},"geometry":{"type":"Point","coordinates":[180.0,0.0]}}',
        '{"type":"Feature","properties":{"wp_id":"a"},"geometry":{"type":"Point","coordinates":[0.0,-90.5]}}',
        '{"type":"Feature","properties":{"wp_id":"a"},"geometry":{"type":"Point","coordinates":[0.0,0.0,1e309]}}',
        '{"type":"Feature","properties":{"wp_id":"a","obs_sol":"ten"},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":"a","obs_sol":12.5},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":"a","obs_elev_m":"bad"},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{"type":"Feature","properties":{"wp_id":"a","obs_dist_m":1e309},"geometry":{"type":"Point","coordinates":[0,0]}}',
        '{invalid-json',
      ];

      for (final json in invalidCases) {
        expect(
          () => parser.parseWaypoints(
            json,
            idKey: 'wp_id',
            solKey: 'obs_sol',
            elevationKey: 'obs_elev_m',
            distanceKey: 'obs_dist_m',
          ),
          throwsFormatException,
          reason: 'Expected FormatException for $json',
        );
      }
    });
  });
}
