import 'dart:async';

import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/rover.dart';
import 'package:explorador_marte/domain/entities/rover_region.dart';
import 'package:explorador_marte/domain/errors/rover_failure.dart';
import 'package:explorador_marte/domain/repositories/rover_repository.dart';
import 'package:explorador_marte/domain/usecases/load_rover_region.dart';
import 'package:explorador_marte/presentation/explorer_app.dart';
import 'package:explorador_marte/presentation/pages/explorer_page.dart';
import 'package:explorador_marte/presentation/theme/explorer_theme.dart';
import 'package:explorador_marte/presentation/viewmodels/explorer_viewmodel.dart';
import 'package:explorador_marte/presentation/widgets/rover_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

final class _FakeRoverRepository implements RoverRepository {
  _FakeRoverRepository(this._handler);

  Future<RoverRegion> Function(RoverId rover) _handler;

  set handler(Future<RoverRegion> Function(RoverId rover) next) {
    _handler = next;
  }

  @override
  Future<RoverRegion> load(RoverId rover) => _handler(rover);
}

RoverRegion _perseveranceFixture() {
  return RoverRegion(
    rover: RoverId.perseverance,
    traverses: <List<GeoCoordinate>>[
      <GeoCoordinate>[
        GeoCoordinate(latitude: 18.4400, longitude: 77.4450),
        GeoCoordinate(latitude: 18.4450, longitude: 77.4500),
        GeoCoordinate(latitude: 18.4500, longitude: 77.4550),
      ],
    ],
    waypoints: <RoverWaypoint>[
      RoverWaypoint(
        id: 'p_0',
        coordinate: GeoCoordinate(latitude: 18.4400, longitude: 77.4450),
        sol: 0,
        elevationMeters: 0.0,
        cumulativeDistanceMeters: 0.0,
      ),
      RoverWaypoint(
        id: 'p_mid',
        coordinate: GeoCoordinate(latitude: 18.4450, longitude: 77.4500),
        sol: 15,
        elevationMeters: -2569.5,
        cumulativeDistanceMeters: 120.0,
      ),
      RoverWaypoint(
        id: 'p_missing',
        coordinate: GeoCoordinate(latitude: 18.4500, longitude: 77.4550),
      ),
    ],
    sources: const <DataProvenance>[
      DataProvenance(
        label: 'Puntos de paso',
        sourceUrl: 'https://mars.nasa.gov/mmgis-maps/M20/Layers/json/M20_waypoints.json',
        credit: 'NASA/JPL-Caltech · MMGIS',
        snapshotLabel: '06 dic 2026 · sols 13–2022',
        coordinateReference:
            'Marte · latitud planetocéntrica y longitud este (°)',
      ),
    ],
  );
}

RoverRegion _curiosityFixture() {
  return RoverRegion(
    rover: RoverId.curiosity,
    traverses: <List<GeoCoordinate>>[
      <GeoCoordinate>[
        GeoCoordinate(latitude: -4.5895, longitude: 137.4416),
        GeoCoordinate(latitude: -4.5910, longitude: 137.4430),
      ],
    ],
    waypoints: <RoverWaypoint>[
      RoverWaypoint(
        id: 'c_0',
        coordinate: GeoCoordinate(latitude: -4.5895, longitude: 137.4416),
        sol: 3,
        elevationMeters: -4500.97,
      ),
    ],
    sources: const <DataProvenance>[
      DataProvenance(
        label: 'Puntos de paso',
        sourceUrl: 'https://mars.nasa.gov/mmgis-maps/MSL/Layers/json/MSL_waypoints.json',
        credit: 'NASA/JPL-Caltech · MMGIS',
        snapshotLabel: '06 dic 2026 · sols 3–5093',
        coordinateReference:
            'Marte · latitud planetocéntrica y longitud este (°)',
      ),
    ],
  );
}

double _shortestLongitudeDeltaDeg(double a, double b) {
  var delta = (a - b) % 360.0;
  if (delta >= 180.0) delta -= 360.0;
  if (delta < -180.0) delta += 360.0;
  return delta.abs();
}

void main() {
  group('ExplorerViewModel', () {
    test(
      'ignores stale Perseverance response after switching to Curiosity',
      () async {
        final pCompleter = Completer<RoverRegion>();
        final cCompleter = Completer<RoverRegion>();
        final repo = _FakeRoverRepository((rover) {
          return rover == RoverId.perseverance
              ? pCompleter.future
              : cCompleter.future;
        });
        final vm = ExplorerViewModel(LoadRoverRegion(repo));
        addTearDown(vm.dispose);

        final pLoad = vm.load(RoverId.perseverance);
        expect(vm.isLoading, isTrue);

        final cLoad = vm.selectRover(RoverId.curiosity);
        expect(vm.selectedRover, RoverId.curiosity);

        cCompleter.complete(_curiosityFixture());
        await cLoad;

        expect(vm.isReady, isTrue);
        expect(vm.region?.rover, RoverId.curiosity);
        expect(vm.selectedWaypoint, isNull);

        pCompleter.complete(_perseveranceFixture());
        await pLoad;

        expect(vm.isReady, isTrue);
        expect(vm.selectedRover, RoverId.curiosity);
        expect(vm.region?.rover, RoverId.curiosity);
      },
    );

    test('surfaces failure and recovers on retry', () async {
      final repo = _FakeRoverRepository((_) async {
        throw const RoverFailure(
          kind: RoverFailureKind.invalidData,
          message: 'Instantánea inválida.',
        );
      });
      final vm = ExplorerViewModel(LoadRoverRegion(repo));
      addTearDown(vm.dispose);

      await vm.load(RoverId.perseverance);
      expect(vm.hasError, isTrue);
      expect(vm.failureKind, RoverFailureKind.invalidData);
      expect(vm.errorMessage, 'Instantánea inválida.');

      repo.handler = (_) async => _perseveranceFixture();
      await vm.retry();

      expect(vm.isReady, isTrue);
      expect(vm.hasError, isFalse);
      expect(vm.errorMessage, isNull);
      expect(vm.region?.rover, RoverId.perseverance);
    });
  });

  group('Explorer UI compact responsiveness and rover flows', () {
    testWidgets(
      'shows a recoverable asset error, empty state, and map on retry',
      (tester) async {
        var attempt = 0;
        final vm = ExplorerViewModel(
          LoadRoverRegion(
            _FakeRoverRepository((rover) async {
              switch (attempt++) {
                case 0:
                  throw const RoverFailure(
                    kind: RoverFailureKind.missingAsset,
                    message: 'Falta un archivo del mapa instalado.',
                  );
                case 1:
                  return RoverRegion(
                    rover: rover,
                    traverses: [],
                    waypoints: [],
                    sources: [],
                  );
                default:
                  return _perseveranceFixture();
              }
            }),
          ),
        );
        addTearDown(vm.dispose);
        await vm.load(RoverId.perseverance);
        await tester.pumpWidget(
          ChangeNotifierProvider<ExplorerViewModel>.value(
            value: vm,
            child: const ExplorerApp(),
          ),
        );
        await tester.pumpAndSettle();
        final retry = find.byKey(const ValueKey('retry-load'));
        expect(
          find.text('Falta un archivo del mapa instalado.'),
          findsOneWidget,
        );
        expect(find.byType(RoverMap), findsNothing);
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(find.text('Sin datos en esta instantánea'), findsOneWidget);
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(find.byType(RoverMap), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders 360x640 compact flow, toggles Curiosity, and shows zero vs missing fields',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = _FakeRoverRepository((rover) async {
          return rover == RoverId.perseverance
              ? _perseveranceFixture()
              : _curiosityFixture();
        });
        final vm = ExplorerViewModel(LoadRoverRegion(repo));
        addTearDown(vm.dispose);
        unawaited(vm.load(RoverId.perseverance));

        await tester.pumpWidget(
          ChangeNotifierProvider<ExplorerViewModel>.value(
            value: vm,
            child: const ExplorerApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Puntos de paso (3)'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('waypoint-p_0')));
        await tester.pumpAndSettle();
        expect(find.text('Sol 0'), findsOneWidget);
        expect(find.text('0.00 m (areoide)'), findsOneWidget);
        expect(find.text('0.0 m'), findsOneWidget);

        await tester.tap(find.text('Lista'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('waypoint-p_missing')),
          120,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey('waypoints-list')),
            matching: find.byType(Scrollable),
          ),
        );
        final missing = find.byKey(const ValueKey('waypoint-p_missing'));
        await tester.ensureVisible(missing);
        await tester.pumpAndSettle();
        await tester.tap(missing);
        await tester.pumpAndSettle();
        expect(find.text('No disponible'), findsNWidgets(3));

        await tester.tap(find.byKey(const ValueKey('select-curiosity')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Puntos de paso (1)'), findsOneWidget);
        expect(find.byKey(const ValueKey('waypoint-c_0')), findsOneWidget);
      },
    );

    testWidgets('renders 360x640 at 2x text scale without layout exceptions', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeRoverRepository((_) async => _perseveranceFixture());
      final vm = ExplorerViewModel(LoadRoverRegion(repo));
      addTearDown(vm.dispose);
      await vm.load(RoverId.perseverance);

      await tester.pumpWidget(
        ChangeNotifierProvider<ExplorerViewModel>.value(
          value: vm,
          child: MaterialApp(
            theme: ExplorerTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
            home: const ExplorerPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('select-curiosity')), findsOneWidget);
      expect(find.byType(RoverMap), findsOneWidget);
    });
  });

  group('RoverMap projection and gesture handling', () {
    test('round-trips geo -> screen -> geo under nontrivial transform for two viewport sizes', () {
      final region = _perseveranceFixture();
      final controller = TransformationController(
        Matrix4.identity()
          ..setEntry(0, 0, 3.25)
          ..setEntry(1, 1, 3.25)
          ..setEntry(0, 3, -48.5)
          ..setEntry(1, 3, 27.25),
      );
      addTearDown(controller.dispose);

      for (final viewportSize in const <Size>[Size(320, 220), Size(760, 520)]) {
        final mathModel = RoverMapViewportMath.fit(
          region: region,
          viewportSize: viewportSize,
        );
        for (final wp in region.waypoints) {
          final screenPt = mathModel.geoToScreen(
            wp.coordinate,
            controller.value,
          );
          final roundTrip = mathModel.screenToGeo(screenPt, controller);

          expect(
            (roundTrip.latitude - wp.coordinate.latitude).abs(),
            lessThanOrEqualTo(1e-6),
          );
          expect(
            _shortestLongitudeDeltaDeg(
              roundTrip.longitude,
              wp.coordinate.longitude,
            ),
            lessThanOrEqualTo(1e-6),
          );
        }
      }
    });

    testWidgets(
      'drag pans without selecting while tap hits waypoint and inverse geo',
      (tester) async {
        final region = _perseveranceFixture();
        final controller = TransformationController();
        addTearDown(controller.dispose);

        RoverWaypoint? selected;
        GeoCoordinate? tappedCoord;

        await tester.pumpWidget(
          MaterialApp(
            theme: ExplorerTheme.dark(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 400,
                  height: 320,
                  child: RoverMap(
                    region: region,
                    controller: controller,
                    onWaypointSelected: (wp) => selected = wp,
                    onCoordinateTapped: (coord) => tappedCoord = coord,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.drag(
          find.byType(InteractiveViewer),
          const Offset(36, -24),
        );
        await tester.pumpAndSettle();

        expect(selected, isNull);
        expect(tappedCoord, isNull);
        expect(controller.value, isNot(Matrix4.identity()));

        final mapState = tester.state<RoverMapState>(find.byType(RoverMap));
        final middleWp = region.waypoints[1];
        final screenOffset = mapState.viewportMath!.geoToScreen(
          middleWp.coordinate,
          controller.value,
        );
        final viewerTopLeft = tester.getTopLeft(find.byType(InteractiveViewer));

        await tester.tapAt(viewerTopLeft + screenOffset);
        await tester.pumpAndSettle();

        expect(selected?.id, middleWp.id);
        expect(tappedCoord, isNotNull);
        expect(
          (tappedCoord!.latitude - middleWp.coordinate.latitude).abs(),
          lessThanOrEqualTo(1e-6),
        );
        expect(
          _shortestLongitudeDeltaDeg(
            tappedCoord!.longitude,
            middleWp.coordinate.longitude,
          ),
          lessThanOrEqualTo(1e-6),
        );
      },
    );
  });
}
