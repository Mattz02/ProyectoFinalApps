import 'dart:math' as math;

import 'package:explorador_marte/domain/entities/expedition.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/errors/expedition_failure.dart';
import 'package:explorador_marte/domain/usecases/calculate_mission_budget.dart';
import 'package:explorador_marte/domain/usecases/load_rover_region.dart';
import 'package:explorador_marte/domain/usecases/save_expedition.dart';
import 'package:explorador_marte/presentation/pages/expedition_editor_page.dart';
import 'package:explorador_marte/presentation/theme/explorer_theme.dart';
import 'package:explorador_marte/presentation/viewmodels/expedition_editor_viewmodel.dart';
import 'package:explorador_marte/presentation/widgets/rover_map.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'expedition_editor_viewmodel_test.dart' hide main;

const _nameError = 'Escribe un nombre para la expedición (1 a 80 caracteres).';

void main() {
  late FakeExpeditionRepository expRepo;
  late ExpeditionEditorViewModel vm;
  late List<Expedition> saved;

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(800, 1000),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    expRepo = FakeExpeditionRepository();
    saved = [];
    vm = ExpeditionEditorViewModel(
      loadRegion: LoadRoverRegion(FakeRoverRepository()),
      saveExpedition: SaveExpedition(expRepo, clock: () => fixedTime),
    );
    addTearDown(vm.dispose);
    await vm.initialize();
    await tester.pumpWidget(
      ChangeNotifierProvider<ExpeditionEditorViewModel>.value(
        value: vm,
        child: Provider<CalculateMissionBudget>.value(
          value: const CalculateMissionBudget(),
          child: MaterialApp(
            theme: ExplorerTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: ExpeditionEditorPage(onSaved: saved.add),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selectAddMode(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('mode-add')));
    await tester.pumpAndSettle();
  }

  Finder mapFinder() => find.byKey(const ValueKey('planning-map'));

  Offset sceneToGlobal(WidgetTester tester, Offset scenePoint) =>
      tester.getTopLeft(mapFinder()) + scenePoint;

  void addThree() {
    vm.addPoint(at(18.44, 77.45));
    vm.addPoint(at(18.45, 77.45));
    vm.addPoint(at(18.47, 77.45));
  }

  String coordText(int i) {
    final c = vm.points[i].coordinate;
    return '${c.latitude.toStringAsFixed(5)}°, '
        '${c.longitude.toStringAsFixed(5)}° E';
  }

  void expectTileHas(int tile, String text) {
    expect(
      find.descendant(
        of: find.byKey(ValueKey('route-point-$tile')),
        matching: find.text(text),
      ),
      findsOneWidget,
    );
  }

  group('map gestures (AC04)', () {
    testWidgets('transformed and resized map selects free and snapped points', (
      tester,
    ) async {
      await pumpPage(tester);
      await selectAddMode(tester);
      final viewer = find.descendant(
        of: mapFinder(),
        matching: find.byType(InteractiveViewer),
      );
      final originalSize = tester.getSize(viewer);
      final center = tester.getCenter(viewer);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: center - Offset(0, originalSize.height / 3),
          scrollDelta: const Offset(0, -48),
        ),
      );
      await tester.pumpAndSettle();
      final controller = tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!;
      expect(controller.value.getMaxScaleOnAxis(), greaterThan(1.2));
      final beforeDrag = controller.value.getTranslation();
      await tester.timedDragFrom(
        center,
        const Offset(-30, 38),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();
      expect(controller.value.getTranslation(), isNot(beforeDrag));
      expect(vm.points, isEmpty);

      tester.view.physicalSize = const Size(840, 1060);
      await tester.pumpAndSettle();
      expect(tester.getSize(viewer), isNot(originalSize));
      final origin = tester.getTopLeft(viewer);
      final size = tester.getSize(viewer);
      final rect = origin & size;
      final free = at(18.445, 77.45);
      final known = at(18.45, 77.455); // Synthetic p_1.
      // Independently fit the symmetric 0.01° × 0.01° fixture with 28 dp
      // padding. Radius cancels when both spans and offsets use degree units.
      final longitudeScale = math.cos(18.445 * math.pi / 180);
      final pixelsPerDegree = math.min(
        (size.width - 56) / (0.01 * longitudeScale),
        (size.height - 56) / 0.01,
      );
      Offset pixelFor(GeoCoordinate coordinate) =>
          origin +
          MatrixUtils.transformPoint(
            controller.value,
            Offset(
              size.width / 2 +
                  (coordinate.longitude - 77.45) *
                      longitudeScale *
                      pixelsPerDegree,
              size.height / 2 -
                  (coordinate.latitude - 18.445) * pixelsPerDegree,
            ),
          );
      expect(rect.contains(pixelFor(free)), isTrue);
      await tester.tapAt(pixelFor(free));
      await tester.pumpAndSettle();
      expect(vm.points.single.sourceWaypointId, isNull);
      expect(
        vm.points.single.coordinate.latitude,
        closeTo(free.latitude, 1e-6),
      );
      expect(
        vm.points.single.coordinate.longitude,
        closeTo(free.longitude, 1e-6),
      );

      final nearWaypoint = pixelFor(known) + const Offset(-7, 5);
      expect(
        rect.contains(nearWaypoint),
        isTrue,
        reason: '$nearWaypoint in $rect',
      );
      await tester.tapAt(nearWaypoint);
      await tester.pumpAndSettle();
      expect(vm.points, hasLength(2));
      expect(vm.points.last.sourceWaypointId, 'p_1');
      expect(vm.points.last.coordinate.latitude, known.latitude);
      expect(vm.points.last.coordinate.longitude, known.longitude);
    });

    testWidgets('tap in add mode adds a numbered point at the tapped geo', (
      tester,
    ) async {
      await pumpPage(tester);
      await selectAddMode(tester);
      final math = tester.state<RoverMapState>(mapFinder()).viewportMath!;
      // Scene point away from any waypoint (traverse is diagonal; go off it).
      final size = tester.getSize(mapFinder());
      final scene = Offset(size.width * 0.5 + 90, size.height * 0.5 - 70);
      final expected = math.sceneToGeo(scene);
      await tester.tapAt(sceneToGlobal(tester, scene));
      await tester.pumpAndSettle();

      expect(vm.points.length, 1);
      expect(vm.points.single.sourceWaypointId, isNull);
      expect(
        (vm.points.single.coordinate.latitude - expected.latitude).abs(),
        lessThanOrEqualTo(1e-6),
      );
      expect(
        (vm.points.single.coordinate.longitude - expected.longitude).abs(),
        lessThanOrEqualTo(1e-6),
      );
      expectTileHas(0, 'Inicio de la ruta');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('route-point-0')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('drag and two-finger pinch add no point', (tester) async {
      await pumpPage(tester);
      await selectAddMode(tester);
      final center = tester.getCenter(mapFinder());
      await tester.dragFrom(
        center + const Offset(40, 30),
        const Offset(60, 40),
      );
      await tester.pumpAndSettle();
      expect(vm.points, isEmpty);

      final g1 = await tester.startGesture(
        center - const Offset(20, 0),
        pointer: 1,
      );
      final g2 = await tester.startGesture(
        center + const Offset(20, 0),
        pointer: 2,
      );
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await g1.moveBy(const Offset(-12, 0));
        await g2.moveBy(const Offset(12, 0));
        await tester.pump();
      }
      await g1.up();
      await g2.up();
      await tester.pumpAndSettle();
      expect(vm.points, isEmpty);
    });

    testWidgets('tap in navigate mode adds nothing', (tester) async {
      await pumpPage(tester);
      expect(vm.planningMode, isTrue); // new expedition starts in plan mode
      await tester.tap(find.byKey(const ValueKey('mode-navigate')));
      await tester.pumpAndSettle();
      expect(vm.planningMode, isFalse);
      final size = tester.getSize(mapFinder());
      await tester.tapAt(
        sceneToGlobal(
          tester,
          Offset(size.width / 2 + 90, size.height / 2 - 70),
        ),
      );
      await tester.pumpAndSettle();
      expect(vm.points, isEmpty);
    });
  });

  group('route list (AC05/AC06)', () {
    testWidgets(
      'AC15 recalculates after assumptions and changes to the route',
      (tester) async {
        await pumpPage(tester);
        addThree();
        await tester.pumpAndSettle();
        final action = find.byKey(const ValueKey('open-mission-budget'));
        expect(
          tester.widget<IconButton>(action).tooltip,
          'Simular presupuesto de misión',
        );
        await tester.tap(action);
        await tester.pumpAndSettle();
        // 0.03° × 3389.5 × π / 180 = 1.7747… km.
        expect(find.text('Distancia modelada: 1,77 km'), findsOneWidget);
        expect(find.text('Tiempo en movimiento: 0,44 h'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('budget-duration')),
          '0,5',
        );
        await tester.pumpAndSettle();
        expect(find.text('Excede el presupuesto modelado'), findsOneWidget);
        expect(find.text('Saldo de tiempo: −0,07 h'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        vm.removePoint(2);
        await tester.pumpAndSettle();
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.text('Tiempo en movimiento: 0,15 h'), findsOneWidget);
        expect(find.text('Dentro del presupuesto modelado'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('budget-reserve')),
          '100',
        );
        await tester.pumpAndSettle();
        expect(find.text('Ingresa 0 o más, y menos de 100.'), findsOneWidget);
        expect(find.text('Tiempo en movimiento: 0,15 h'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('order, move, remove, undo and total semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);
      addThree();
      await tester.pumpAndSettle();

      expectTileHas(0, 'Inicio de la ruta');
      expectTileHas(0, '18.44000°, 77.45000° E');
      expectTileHas(1, '18.45000°, 77.45000° E');
      expectTileHas(2, '18.47000°, 77.45000° E');

      // Oracle: 0.03 deg of meridian = 1.7748 km -> "1.77 km".
      expect(
        tester.getSemantics(find.byKey(const ValueKey('route-total'))).label,
        startsWith('Ruta de 3 puntos, distancia total modelada 1.77 km'),
      );

      await tester.tap(find.byKey(const ValueKey('move-down-0')));
      await tester.pumpAndSettle();
      expectTileHas(0, '18.45000°, 77.45000° E');
      expectTileHas(1, '18.44000°, 77.45000° E');
      // 0.01 + 0.03 deg = 2.37 km (59.1585 km/deg * 0.04).
      expect(
        tester.getSemantics(find.byKey(const ValueKey('route-total'))).label,
        startsWith('Ruta de 3 puntos, distancia total modelada 2.37 km'),
      );

      await tester.tap(find.byKey(const ValueKey('move-up-1')));
      await tester.pumpAndSettle();
      expectTileHas(0, '18.44000°, 77.45000° E');

      await tester.tap(find.byKey(const ValueKey('remove-point-1')));
      await tester.pumpAndSettle();
      expect(vm.points.length, 2);
      expect(find.byKey(const ValueKey('route-point-2')), findsNothing);
      expectTileHas(1, '18.47000°, 77.45000° E');

      await tester.tap(find.byKey(const ValueKey('undo-edit')));
      await tester.pumpAndSettle();
      expect(vm.points.length, 3);
      expectTileHas(1, '18.45000°, 77.45000° E');
      expect(coordText(2), '18.47000°, 77.45000° E');
      semantics.dispose();
    });
  });

  group('add by coordinates', () {
    testWidgets('invalid text errors; valid in-region coordinate adds', (
      tester,
    ) async {
      await pumpPage(tester);
      await tester.tap(find.byKey(const ValueKey('add-by-coordinates')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('coordinate-latitude')),
        'abc',
      );
      await tester.enterText(
        find.byKey(const ValueKey('coordinate-longitude')),
        '77,45',
      );
      await tester.tap(find.byKey(const ValueKey('coordinate-submit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Escribe una latitud'), findsOneWidget);
      expect(find.textContaining('Escribe una longitud'), findsNothing);
      expect(vm.points, isEmpty);

      await tester.enterText(
        find.byKey(const ValueKey('coordinate-latitude')),
        '18,445',
      );
      await tester.tap(find.byKey(const ValueKey('coordinate-submit')));
      await tester.pumpAndSettle();
      expect(vm.points.length, 1);
      expect(vm.points.single.coordinate.latitude, closeTo(18.445, 1e-12));
      expect(vm.points.single.coordinate.longitude, closeTo(77.45, 1e-12));
    });
  });

  group('save', () {
    testWidgets(
      'AC07 repository validation issues are visible and recoverable',
      (tester) async {
        await pumpPage(tester);
        final name = find.byKey(const ValueKey('expedition-name'));
        final save = find.byKey(const ValueKey('save-expedition'));
        await tester.enterText(name, 'Ruta localmente válida');
        addThree();
        expRepo.failWith = const ExpeditionFailure(
          kind: ExpeditionFailureKind.validation,
          message: 'Raw repository message (not shown)',
          issues: [ExpeditionIssue(ExpeditionIssueKind.regionMismatch)],
        );
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(saved, isEmpty);
        expect(vm.isDirty, isTrue);
        expect(
          find.textContaining('La ruta no corresponde a la región cargada.'),
          findsOneWidget,
        );
        expect(find.textContaining('Raw repository'), findsNothing);
        await tester.enterText(name, 'Ruta corregida');
        await tester.pumpAndSettle();
        expect(vm.issues, isEmpty);

        expRepo.failWith = null;
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(saved.single.name, 'Ruta corregida');
        expect(saved.single.points, hasLength(3));
      },
    );

    testWidgets('blank name shows the Spanish error and does not write', (
      tester,
    ) async {
      await pumpPage(tester);
      addThree();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('save-expedition')));
      await tester.pumpAndSettle();
      expect(find.text(_nameError), findsOneWidget);
      expect(saved, isEmpty);
      expect(expRepo.createCalls, 0);
    });

    testWidgets('valid data calls onSaved', (tester) async {
      await pumpPage(tester);
      addThree();
      await tester.enterText(
        find.byKey(const ValueKey('expedition-name')),
        '  Delta sintético  ',
      );
      await tester.tap(find.byKey(const ValueKey('save-expedition')));
      await tester.pumpAndSettle();
      expect(saved.length, 1);
      expect(saved.single.name, 'Delta sintético');
      expect(saved.single.points.length, 3);
      expect(expRepo.createCalls, 1);
    });
  });

  group('discard confirmation (AC06)', () {
    Future<void> pumpPushed(WidgetTester tester) async {
      await pumpPage(tester);
      // Rebuild: put the editor on top of a home route.
      await tester.pumpWidget(
        ChangeNotifierProvider<ExpeditionEditorViewModel>.value(
          value: vm,
          child: MaterialApp(
            theme: ExplorerTheme.dark(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ExpeditionEditorPage(),
                      ),
                    ),
                    child: const Text('abrir'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      vm.addPoint(at(18.44, 77.45));
      await tester.pumpAndSettle();
    }

    testWidgets('keep-editing stays, confirm-discard pops', (tester) async {
      await pumpPushed(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar cambios?'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('keep-editing')));
      await tester.pumpAndSettle();
      expect(find.byType(ExpeditionEditorPage), findsOneWidget);
      expect(find.text('¿Descartar cambios?'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-discard')));
      await tester.pumpAndSettle();
      expect(find.byType(ExpeditionEditorPage), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });
  });

  group('responsive and text scale (AC21)', () {
    testWidgets('AC21 coordinate entry works with Tab, Next and Done', (
      tester,
    ) async {
      await pumpPage(tester, size: const Size(360, 640), textScale: 2);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      await tester.pumpAndSettle();
      final add = find.byKey(const ValueKey('add-by-coordinates'));
      final addElement = tester.element(add);
      bool addHasFocus() =>
          FocusManager.instance.primaryFocus?.context?.visitAncestorFor(
            addElement,
          ) ??
          false;
      for (var i = 0; i < 25 && !addHasFocus(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(addHasFocus(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      final latitude = find.byKey(const ValueKey('coordinate-latitude'));
      final longitude = find.byKey(const ValueKey('coordinate-longitude'));
      await tester.enterText(latitude, '18,44');
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final longitudeInput = tester.widget<EditableText>(
        find.descendant(of: longitude, matching: find.byType(EditableText)),
      );
      expect(longitudeInput.focusNode.hasPrimaryFocus, isTrue);
      tester.testTextInput.enterText('77,45');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(latitude, findsNothing);
      expect(vm.points.single.coordinate.latitude, 18.44);
      expect(vm.points.single.coordinate.longitude, 77.45);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC21 name retains IME focus and selection through insets', (
      tester,
    ) async {
      await pumpPage(tester, size: const Size(412, 915));
      final name = find.byKey(const ValueKey('expedition-name'));
      final editable = find.descendant(
        of: name,
        matching: find.byType(EditableText),
      );
      await tester.enterText(name, 'Ruta Marte');
      const selection = TextSelection(baseOffset: 5, extentOffset: 10);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(text: 'Ruta Marte', selection: selection),
      );
      await tester.pumpAndSettle();
      final before = tester.widget<EditableText>(editable);
      expect(before.focusNode.hasPrimaryFocus, isTrue);

      tester.view.viewInsets = const FakeViewPadding(bottom: 360);
      await tester.pumpAndSettle();
      final after = tester.widget<EditableText>(editable);
      expect(after.focusNode.hasPrimaryFocus, isTrue);
      expect(after.controller.selection, selection);
      expect(tester.testTextInput.hasAnyClients, isTrue);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Ruta Jezero',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      await tester.pumpAndSettle();
      expect(vm.name, 'Ruta Jezero');

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(editable).focusNode.hasPrimaryFocus,
        isTrue,
      );
      expect(tester.takeException(), isNull);
      expect(expRepo.createCalls, 0);
    });

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 2.0),
      (const Size(412, 915), 1.0),
      (const Size(412, 915), 2.0),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()} at $scale', (
        tester,
      ) async {
        await pumpPage(tester, size: size, textScale: scale);
        addThree();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final screen = Offset.zero & size;
        for (final key in ['save-expedition', 'undo-edit']) {
          final finder = find.byKey(ValueKey(key));
          expect(finder, findsOneWidget);
          expect(
            screen.contains(tester.getCenter(finder)),
            isTrue,
            reason: key,
          );
        }
        await tester.tap(find.byKey(const ValueKey('undo-edit')));
        await tester.pumpAndSettle();
        expect(vm.points.length, 2);
        await tester.tap(find.byKey(const ValueKey('save-expedition')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}

extension on BuildContext {
  bool visitAncestorFor(Element target) {
    var found = false;
    visitAncestorElements((ancestor) {
      if (ancestor != target) return true;
      found = true;
      return false;
    });
    return found;
  }
}
