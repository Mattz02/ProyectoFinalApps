import 'dart:convert';

import 'package:explorador_marte/data/datasources/rover_asset_datasource.dart';
import 'package:explorador_marte/data/repositories/rover_repository_impl.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/errors/rover_failure.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _AssetOverride = Future<ByteData> Function(String key);

final class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this._delegate, this._overrides);

  final AssetBundle _delegate;
  final Map<String, _AssetOverride> _overrides;

  @override
  Future<ByteData> load(String key) {
    final override = _overrides[key];
    if (override != null) {
      return override(key);
    }
    return _delegate.load(key);
  }
}

ByteData _utf8ByteData(String value) {
  return ByteData.sublistView(utf8.encode(value));
}

Matcher _throwsRoverFailure(RoverFailureKind kind) {
  return throwsA(
    isA<RoverFailure>().having((failure) => failure.kind, 'kind', kind),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RoverRepositoryImpl bundled NASA/JPL snapshots', () {
    final repository = RoverRepositoryImpl(RoverAssetDataSource(rootBundle));

    test(
      'loads verified Perseverance snapshot counts, sources, and first point',
      () async {
        final region = await repository.load(RoverId.perseverance);

        expect(region.rover, RoverId.perseverance);
        expect(region.traverses, hasLength(559));
        expect(region.waypoints, hasLength(708));
        expect(region.sources, hasLength(2));
        for (final source in region.sources) {
          expect(source.credit, isNotEmpty);
          expect(source.snapshotLabel, isNotEmpty);
          expect(source.coordinateReference, isNotEmpty);
          expect(source.sourceUrl, startsWith('https://mars.nasa.gov/'));
        }

        final first = region.waypoints.first;
        expect(first.id, '3_0');
        expect(first.coordinate.latitude, closeTo(18.44462715, 1e-8));
        expect(first.coordinate.longitude, closeTo(77.45088572, 1e-8));
        expect(first.cumulativeDistanceMeters, 0.0);
      },
    );

    test(
      'loads verified Curiosity snapshot counts, sources, and first point',
      () async {
        final region = await repository.load(RoverId.curiosity);

        expect(region.rover, RoverId.curiosity);
        expect(region.traverses, hasLength(1325));
        expect(region.waypoints, hasLength(1394));
        expect(region.sources, hasLength(2));
        for (final source in region.sources) {
          expect(source.credit, isNotEmpty);
          expect(source.snapshotLabel, isNotEmpty);
          expect(source.coordinateReference, isNotEmpty);
          expect(source.sourceUrl, startsWith('https://mars.nasa.gov/'));
        }

        final first = region.waypoints.first;
        expect(first.id, '2_0');
        expect(first.coordinate.latitude, closeTo(-4.589467, 1e-6));
        expect(first.coordinate.longitude, closeTo(137.441633, 1e-6));
        expect(first.cumulativeDistanceMeters, isNull);
      },
    );
  });

  group('RoverRepositoryImpl AC11 adversarial and missing asset handling', () {
    test(
      'rejects manifest with unverified swapped CRS label as invalidData',
      () {
        final bundle = _FakeAssetBundle(rootBundle, {
          'assets/manifest.json': (key) async {
            final manifest = jsonDecode(
              await rootBundle.loadString(key),
            ) as Map<String, Object?>;
            manifest['coordinateReference'] = 'Earth WGS84 (EPSG:4326)';
            return _utf8ByteData(jsonEncode(manifest));
          },
        });
        final repository = RoverRepositoryImpl(RoverAssetDataSource(bundle));

        expect(
          () => repository.load(RoverId.perseverance),
          _throwsRoverFailure(RoverFailureKind.invalidData),
        );
      },
    );

    test('rejects manifest mapping elevationMeters to sol as invalidData', () {
      final bundle = _FakeAssetBundle(rootBundle, {
        'assets/manifest.json': (key) async {
          final manifest = jsonDecode(
            await rootBundle.loadString(key),
          ) as Map<String, Object?>;
          final datasets = (manifest['datasets']! as List<Object?>)
              .cast<Map<String, Object?>>();
          final waypointsEntry = datasets.firstWhere(
            (entry) =>
                entry['rover'] == 'perseverance' &&
                entry['kind'] == 'waypoints',
          );
          final fields = waypointsEntry['fields']! as Map<String, Object?>;
          fields['elevationMeters'] = 'sol';
          return _utf8ByteData(jsonEncode(manifest));
        },
      });
      final repository = RoverRepositoryImpl(RoverAssetDataSource(bundle));

      expect(
        () => repository.load(RoverId.perseverance),
        _throwsRoverFailure(RoverFailureKind.invalidData),
      );
    });

    test('rejects same-length valid-coordinate digit change via hash mismatch as invalidData', () {
      const path = 'assets/data/perseverance/M20_waypoints.json';
      final bundle = _FakeAssetBundle(rootBundle, {
        path: (key) async {
          final originalBytes = await rootBundle.load(key);
          final originalText = utf8.decode(
            originalBytes.buffer.asUint8List(
              originalBytes.offsetInBytes,
              originalBytes.lengthInBytes,
            ),
          );
          final mutatedText = originalText.replaceFirst(
            '18.44462715',
            '18.44462716',
          );
          expect(mutatedText, isNot(originalText));
          final mutatedBytes = utf8.encode(mutatedText);
          expect(mutatedBytes.length, originalBytes.lengthInBytes);
          return ByteData.sublistView(mutatedBytes);
        },
      });
      final repository = RoverRepositoryImpl(RoverAssetDataSource(bundle));

      expect(
        () => repository.load(RoverId.perseverance),
        _throwsRoverFailure(RoverFailureKind.invalidData),
      );
    });

    test('surfaces missing asset as RoverFailureKind.missingAsset', () {
      final bundle = _FakeAssetBundle(rootBundle, {
        'assets/data/perseverance/M20_waypoints.json': (key) async {
          throw FlutterError('Unable to load asset: "$key".');
        },
      });
      final repository = RoverRepositoryImpl(RoverAssetDataSource(bundle));

      expect(
        () => repository.load(RoverId.perseverance),
        _throwsRoverFailure(RoverFailureKind.missingAsset),
      );
    });
  });
}
